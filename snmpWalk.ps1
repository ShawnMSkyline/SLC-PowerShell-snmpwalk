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
		$outFile = Join-Path $PSScriptRoot -ChildPath ($Ip + '_OID_SNMPWalk_Results.csv')
		$results | Export-Csv -Path $outFile -NoTypeInformation
		Write-Host "CSV exported to $outFile"
	}
	$results
}