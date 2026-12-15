# Lab 5, Part A: domain password policy and a baseline GPO for servers
# Run on DC01 as a Domain Admin (it has the GroupPolicy and AD modules; SRV01 does not).

# Password and lockout policy lives at the DOMAIN level. A password policy linked to an OU
# has no effect on domain accounts.
Set-ADDefaultDomainPasswordPolicy -Identity corp.lab -MinPasswordLength 12 `
  -LockoutThreshold 5 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00
Get-ADDefaultDomainPasswordPolicy | Select-Object MinPasswordLength, LockoutThreshold, LockoutDuration

# Server baseline: logon banner + 15-minute idle lock, linked to the Servers OU
$gpo = "SEC - Server Baseline"
New-GPO -Name $gpo | Out-Null
New-GPLink -Name $gpo -Target "OU=Servers,OU=Corp,DC=corp,DC=lab" | Out-Null
$k = "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System"
Set-GPRegistryValue -Name $gpo -Key $k -ValueName LegalNoticeCaption -Type String -Value "CORP.LAB - Authorised use only"
Set-GPRegistryValue -Name $gpo -Key $k -ValueName LegalNoticeText -Type String -Value "This system is monitored. Unauthorised access is prohibited."
Set-GPRegistryValue -Name $gpo -Key $k -ValueName InactivityTimeoutSecs -Type DWord -Value 900

# --- Verify on SRV01 ---
# gpupdate /force
# gpresult /r /scope computer          # SEC - Server Baseline under "Applied Group Policy Objects"
# reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v InactivityTimeoutSecs   # 0x384 = 900
# Sign out and back in: the banner appears before the desktop.
