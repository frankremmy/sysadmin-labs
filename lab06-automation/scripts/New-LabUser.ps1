# Joiner: create a user in their department OU, add their group, log the change.
# Usage: .\New-LabUser.ps1 -First Test -Last Joiner -Dept Finance
param(
  [Parameter(Mandatory)][string]$First,
  [Parameter(Mandatory)][string]$Last,
  [Parameter(Mandatory)][ValidateSet('IT','HR','Finance','Sales')][string]$Dept
)
$ErrorActionPreference = 'Stop'
$log = 'C:\Lab\logs\jml.log'
$sam = "$First.$Last".ToLower()
if (Get-ADUser -Filter "SamAccountName -eq '$sam'") { throw "$sam already exists" }
$pw = Read-Host -AsSecureString "Initial password for $sam"
New-ADUser -Name "$First $Last" -GivenName $First -Surname $Last -SamAccountName $sam `
  -UserPrincipalName "$sam@corp.lab" -Department $Dept `
  -Path "OU=$Dept,OU=Users,OU=Corp,DC=corp,DC=lab" -AccountPassword $pw `
  -ChangePasswordAtLogon $true -Enabled $true
Add-ADGroupMember -Identity "GG-$Dept" -Members $sam
"$(Get-Date -Format s) JOINER $sam dept=$Dept by=$env:USERNAME" | Tee-Object -FilePath $log -Append
