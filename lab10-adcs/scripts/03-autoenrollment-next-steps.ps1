# Lab 10, not yet done: auto-enrolment
# 1. certtmpl.msc on SRV01: duplicate "Computer" -> display name "Lab Computer" (template name LabComputer)
#    Security tab: Domain Computers -> Read, Enroll, Autoenroll. Click OK at the bottom to save.
#    Check it exists:  certutil -template | findstr /i "LabComputer"
# 2. Publish it on the CA:
Add-CATemplate -Name "LabComputer" -Force
# 3. DC01, in an ELEVATED window (a non-elevated window on a DC gets "Access is denied" even as Domain Admin):
$p = "PKI - Certificate Autoenrollment"
New-GPO -Name $p | Out-Null
New-GPLink -Name $p -Target "DC=corp,DC=lab" | Out-Null
Set-GPRegistryValue -Name $p -Key "HKLM\Software\Policies\Microsoft\Cryptography\AutoEnrollment" `
  -ValueName AEPolicy -Type DWord -Value 7   # 7 = enrol, renew, remove revoked
# 4. On a member:  gpupdate /force ; certutil -pulse ; then check Cert:\LocalMachine\My
