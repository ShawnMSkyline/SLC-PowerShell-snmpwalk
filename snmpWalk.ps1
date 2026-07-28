param(
[string]$Ip = 'demo.snmplabs.com',
[int]$Port = 161,
[string]$Community = 'public',
[ValidateSet('Ver1', 'Ver2', 'Ver3')]
[string]$Version = 'Ver2',
[int]$TimeoutMs = 5000,
[int]$Retry = 2,
[string]$ProbeOid = '1.3.6.1.2.1.1.1.0',
[string]$StartOid = '1.3.6.1',
[switch]$ExportCsv
)

# Install-Module -Name Proxx.SNMP
clear-host

function Ensure-ProxxSnmpModule {
$moduleName = 'Proxx.SNMP'

if (Get-Module -ListAvailable -Name $moduleName) {
Import-Module $moduleName -ErrorAction Stop
return $true
}

Write-Warning "$moduleName is not installed."
Write-Host 'Choose install scope:'
Write-Host '  C = CurrentUser (no admin required)'
Write-Host '  A = AllUsers (requires admin rights)'
Write-Host '  N = Do not install'
$installChoice = Read-Host "Install $moduleName now? [C/A/N]"

switch -Regex ($installChoice) {
'^(C|c)$' {
try {
Install-Module -Name $moduleName -Scope CurrentUser -Force -ErrorAction Stop
Import-Module $moduleName -ErrorAction Stop
Write-Host "$moduleName installed successfully for CurrentUser."
return $true
}
catch {
Write-Error "Failed to install/import $moduleName for CurrentUser. $($_.Exception.Message)"
return $false
}
}
'^(A|a)$' {
Write-Warning 'AllUsers install requires admin rights and will open an elevated terminal.'
$launcher = if (Get-Command pwsh -ErrorAction SilentlyContinue) { 'pwsh' } else { 'powershell' }
$installCommand = "Install-Module -Name '$moduleName' -Scope AllUsers -Force; Import-Module '$moduleName'; Write-Host '$moduleName installed for AllUsers.'"
try {
Start-Process -FilePath $launcher -Verb RunAs -ArgumentList @('-NoExit', '-Command', $installCommand) | Out-Null
Write-Host 'Complete installation in the elevated terminal, then rerun this script.'
}
catch {
Write-Error "Failed to launch elevated terminal. $($_.Exception.Message)"
}
return $false
}
default {
Write-Error "Cannot continue without $moduleName. Install it with: Install-Module -Name $moduleName -Scope CurrentUser"
return $false
}
}
}

if (-not (Ensure-ProxxSnmpModule)) {
return
}

# The Proxx.SNMP cmdlets require a literal IP; resolve hostnames up front.
$targetIp = $Ip
$parsedIp = $null
if (-not [System.Net.IPAddress]::TryParse($Ip, [ref]$parsedIp)) {
try {
$resolvedIp = [System.Net.Dns]::GetHostAddresses($Ip) |
Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } |
Select-Object -First 1

if (-not $resolvedIp) {
throw "No IPv4 address found for host '$Ip'."
}

$targetIp = $resolvedIp.IPAddressToString
Write-Host "Resolved $Ip to $targetIp"
}
catch {
Write-Error "Could not resolve hostname '$Ip' to an IPv4 address. $($_.Exception.Message)"
return
}
}

# Keep host and port separate; only send Port when it is non-default.
$snmpArgs = @{
IpAddress = $targetIp
Community = $Community
Version = $Version
TimeOut = $TimeoutMs
Retry = $Retry
}

if ($Port -ne 161) {
$snmpArgs.Port = $Port
}

# Verify auth/connectivity before attempting a full walk.
try {
Invoke-SnmpGet @snmpArgs -Oid $ProbeOid -ErrorAction Stop | Out-Null
Write-Host "SNMP probe succeeded on $Ip`:$Port ($Version/$Community)."
}
catch {
Write-Warning "SNMP probe failed for $Ip`:$Port ($Version/$Community): $($_.Exception.Message)"
Write-Host "Continuing with walk from OID $StartOid."
}

try {
$results = Invoke-SnmpWalk @snmpArgs -Oid $StartOid -Force -ErrorAction Stop
}
catch {
Write-Error "SNMP walk failed for $Ip`:$Port from OID $StartOid. $($_.Exception.Message)"
Write-Host "Try changing community, version (Ver1/Ver2/Ver3), port, firewall/ACL, or SNMP agent binding."
return
}

if (@($results).Count -eq 0) {
Write-Warning "Walk returned 0 rows from OID $StartOid on $Ip`:$Port."
}
else {
Write-Host "Walk returned $(@($results).Count) rows."
if ($ExportCsv) {
$resultsDir = Join-Path $PSScriptRoot -ChildPath 'results'
if (-not (Test-Path $resultsDir)) {
New-Item -Path $resultsDir -ItemType Directory -Force | Out-Null
}
$outFile = Join-Path $resultsDir -ChildPath ($Ip + '_OID_SNMPWalk_Results.csv')
$results | Export-Csv -Path $outFile -NoTypeInformation
Write-Host "CSV exported to $outFile"
}
$results
}


