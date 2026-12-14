# Lab 3, Part B3-B7: OUs, groups, a named admin account, bulk users, Recycle Bin
# Run on DC01 in ONE PowerShell window; later steps reuse $corp.

# --- OU structure ---
$root = "DC=corp,DC=lab"
New-ADOrganizationalUnit -Name "Corp" -Path $root
$corp = "OU=Corp,$root"
"Users","Groups","Servers","Workstations","Service Accounts","_Admin" |
  ForEach-Object { New-ADOrganizationalUnit -Name $_ -Path $corp }
"IT","HR","Finance","Sales" |
  ForEach-Object { New-ADOrganizationalUnit -Name $_ -Path "OU=Users,$corp" }
"IT","HR","Finance","Sales" |
  ForEach-Object { New-ADGroup -Name "GG-$_" -GroupScope Global -GroupCategory Security -Path "OU=Groups,$corp" }

# --- Named admin account (nobody works day to day as Administrator) ---
$pw = Read-Host -AsSecureString "Password for frank.admin"
New-ADUser -Name "Frank Admin" -SamAccountName frank.admin -UserPrincipalName frank.admin@corp.lab `
  -Path "OU=_Admin,$corp" -AccountPassword $pw -Enabled $true
Add-ADGroupMember -Identity "Domain Admins" -Members frank.admin

# --- Bulk users from users.csv (same folder as this script) ---
# The initial password is typed at run time, never stored in the script.
New-Item C:\Lab -ItemType Directory -Force | Out-Null
$initial = Read-Host -AsSecureString "Initial password for new users"
Import-Csv "$PSScriptRoot\users.csv" | ForEach-Object {
  $sam = ("{0}.{1}" -f $_.First, $_.Last).ToLower()
  New-ADUser -Name "$($_.First) $($_.Last)" -GivenName $_.First -Surname $_.Last `
    -SamAccountName $sam -UserPrincipalName "$sam@corp.lab" -Department $_.Dept `
    -Path "OU=$($_.Dept),OU=Users,$corp" -AccountPassword $initial `
    -ChangePasswordAtLogon $true -Enabled $true
  Add-ADGroupMember -Identity "GG-$($_.Dept)" -Members $sam
  "$(Get-Date -Format s) created $sam in $($_.Dept)" | Tee-Object -FilePath C:\Lab\created-users.log -Append
}

# --- AD Recycle Bin (forest-wide: needs Enterprise Admins, e.g. CORP\Administrator) ---
Enable-ADOptionalFeature 'Recycle Bin Feature' -Scope ForestOrConfigurationSet -Target corp.lab -Confirm:$false

# --- Prove it ---
Get-ADOrganizationalUnit -Filter * | Select-Object Name, DistinguishedName
(Get-ADUser -Filter * -SearchBase "OU=Users,$corp").Count
Get-ADGroupMember GG-IT | Select-Object Name
Get-ADGroupMember "Domain Admins" | Select-Object Name
Get-ADOptionalFeature 'Recycle Bin Feature' | Select-Object Name, EnabledScopes   # EnabledScopes must NOT be blank

# --- Restore test ---
Remove-ADUser luca.ferri -Confirm:$false
Get-ADObject -Filter 'samAccountName -eq "luca.ferri"' -IncludeDeletedObjects | Restore-ADObject
Get-ADUser luca.ferri | Select-Object Name, Enabled, DistinguishedName
