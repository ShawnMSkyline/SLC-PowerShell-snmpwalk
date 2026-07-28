# SNMP Walk Utility (PowerShell)

Simple PowerShell script for running an SNMP walk against a target host using the Proxx.SNMP module.

## What This Repo Contains

- snmpWalk.ps1: main script
- results/: generated CSV output folder (tracked folder, CSV files ignored by Git)

## Prerequisites

1. PowerShell 5.1+ or PowerShell 7+
2. Proxx.SNMP module

Install module:

```powershell
Install-Module -Name Proxx.SNMP -Scope CurrentUser
```

## Quick Start

Run with defaults (demo endpoint):

```powershell
./snmpWalk.ps1
```

Run with custom target:

```powershell
./snmpWalk.ps1 -Ip 192.0.2.10 -Community public -Version Ver2
```

Export results to CSV:

```powershell
./snmpWalk.ps1 -ExportCsv
```

## Script Parameters

- Ip: target IP or hostname (default: demo.snmplabs.com)
- Port: SNMP port (default: 161)
- Community: community string (default: public)
- Version: Ver1, Ver2, or Ver3 (default: Ver2)
- TimeoutMs: timeout in milliseconds (default: 5000)
- Retry: retry count (default: 2)
- ProbeOid: probe OID for connectivity check (default: 1.3.6.1.2.1.1.1.0)
- StartOid: root OID for walk (default: 1.3.6.1)
- ExportCsv: when set, writes CSV output to results/

## Notes

- The script resolves hostnames to IPv4 before SNMP calls.
- Probe failure does not stop execution; the walk still runs.
- Some public demo endpoints can return Null for certain OIDs or rate-limit requests.
- If the module is missing, the script prompts for install scope:
  - CurrentUser: no admin rights required
  - AllUsers: opens an elevated terminal and requires admin rights

## Example Troubleshooting

If you get empty results:

1. Try Ver1 and Ver2 to compare behavior.
2. Try a narrower StartOid (for example 1.3.6.1.2.1).
3. Increase TimeoutMs and Retry.
4. Confirm the endpoint allows your source IP.



