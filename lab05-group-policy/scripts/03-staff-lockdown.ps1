# Lab 5, Part C: lock down non-IT staff with a user GPO and security filtering
# Run on DC01 unless marked otherwise.

$g = "USR - Staff Lockdown"
New-GPO -Name $g | Out-Null
New-GPLink -Name $g -Target "OU=Users,OU=Corp,DC=corp,DC=lab" | Out-Null
Set-GPRegistryValue -Name $g -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" -ValueName NoControlPanel -Type DWord -Value 1
Set-GPRegistryValue -Name $g -Key "HKCU\Software\Policies\Microsoft\Windows\System" -ValueName DisableCMD -Type DWord -Value 2   # 2 = block cmd, still allow logon scripts

# Security filtering: only HR, Finance and Sales get Apply.
# Authenticated Users KEEPS Read. Removing it entirely stops computers reading the GPO,
# and the policy then silently fails for everyone.
Set-GPPermission -Name $g -TargetName "Authenticated Users" -TargetType Group -PermissionLevel GpoRead -Replace
"GG-HR","GG-Finance","GG-Sales" | ForEach-Object {
  Set-GPPermission -Name $g -TargetName $_ -TargetType Group -PermissionLevel GpoApply
}

# Test users: known password, no forced change (RDP can't handle a change-password prompt at logon)
$p = Read-Host -AsSecureString "Test password"
"mark.galea","maria.borg" | ForEach-Object {
  Set-ADAccountPassword $_ -Reset -NewPassword $p
  Set-ADUser $_ -ChangePasswordAtLogon $false
}

# --- On SRV01: allow both groups to RDP in ---
# Add-LocalGroupMember -Group "Remote Desktop Users" -Member "CORP\GG-Sales","CORP\GG-IT"

# --- Test (RDP to SRV01 as each user) ---
# gpresult /r /scope user
#   mark.galea (Sales): USR - Staff Lockdown under Applied; Control Panel and cmd blocked
#   maria.borg (IT):    USR - Staff Lockdown filtered out: Denied (Security); both open
