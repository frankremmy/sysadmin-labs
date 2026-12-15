# Leaver: disable (not delete), remove groups, move to the Disabled OU,
# record the date, ticket and old groups in the description, log the change.
# Usage: .\Remove-LabUser.ps1 -Sam test.joiner -Ticket CHG-001
param(
  [Parameter(Mandatory)][string]$Sam,
  [string]$Ticket = 'n/a'
)
$ErrorActionPreference = 'Stop'
$log = 'C:\Lab\logs\jml.log'
$disabledOU = 'OU=Disabled,OU=Corp,DC=corp,DC=lab'
if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$disabledOU'")) {
  New-ADOrganizationalUnit -Name Disabled -Path 'OU=Corp,DC=corp,DC=lab'
}
$u = Get-ADUser $Sam -Properties MemberOf
$groups = $u.MemberOf | ForEach-Object { (Get-ADGroup $_).Name }
Disable-ADAccount $u
$u.MemberOf | ForEach-Object { Remove-ADGroupMember -Identity $_ -Members $u -Confirm:$false }
Set-ADUser $u -Description "Left $(Get-Date -Format yyyy-MM-dd), ticket $Ticket, groups: $($groups -join ', ')"
Move-ADObject $u.DistinguishedName -TargetPath $disabledOU
"$(Get-Date -Format s) LEAVER $Sam ticket=$Ticket removed=[$($groups -join ',')] by=$env:USERNAME" | Tee-Object -FilePath $log -Append
