# First Release Checklist

## Scope

1. Confirm only the intended source files are tracked.
2. Confirm generated output files are excluded.

## Functional Checks

1. Run ./snmpWalk.ps1 with defaults.
2. Run ./snmpWalk.ps1 with a known internal SNMP endpoint.
3. Run ./snmpWalk.ps1 -ExportCsv and verify CSV output is created.

## Documentation Checks

1. README has module install instructions.
2. README has at least one default run and one custom run example.
3. Parameter list in README matches script parameters.

## Repo Hygiene

1. .gitignore excludes results/ and *.csv.
2. No credentials or secrets are hardcoded.
3. Commit message clearly states initial utility baseline.

## Publish

1. Create a new blank repository under personal account.
2. Push this folder as the initial commit.
3. Add a short repository description and topic tags.
