# Lab 5, Part B: which policy wins? (L-S-D-OU order, then Enforced)
# Run on DC01. Check results on SRV01 after each step with:
#   gpupdate /force
#   reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" /v InactivityTimeoutSecs

$t = "TEST - Domain Timeout"
$key = "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System"

# 1. A conflicting policy at the DOMAIN level: 600 seconds instead of 900
New-GPO -Name $t | Out-Null
Set-GPRegistryValue -Name $t -Key $key -ValueName InactivityTimeoutSecs -Type DWord -Value 600
New-GPLink -Name $t -Target "DC=corp,DC=lab" | Out-Null
# SRV01 still shows 0x384 (900): the OU policy applies last, so it wins.

# 2. Enforce the domain link
Set-GPLink -Name $t -Target "DC=corp,DC=lab" -Enforced Yes
# SRV01 now shows 0x258 (600): Enforced beats everything below it.

# 3. Clean up. Check it actually happened: forgetting this leaves an enforced policy
#    overriding the server baseline across the whole domain.
Remove-GPLink -Name $t -Target "DC=corp,DC=lab"
Remove-GPO -Name $t
