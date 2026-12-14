# Lab 3, Part A: turn DC01 into the first domain controller for corp.lab
# Run on DC01, PowerShell as Administrator. Each step was run by hand, in order.

# 1. Look before changing anything
hostname
ipconfig /all

# 2. Rename (reboots)
Rename-Computer -NewName DC01 -Restart

# 3. The built-in Administrator needs a password before promotion
net user Administrator *

# 4. Install the roles. This installs the software only; it does NOT create a domain.
Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools

# 5. Create the forest. This is the step that makes DC01 a domain controller.
#    Prompts for the DSRM (Directory Services Restore Mode) password; store it in a password manager.
Install-ADDSForest -DomainName "corp.lab" -DomainNetbiosName "CORP" -InstallDns `
  -SafeModeAdministratorPassword (Read-Host -AsSecureString "DSRM password") -Force

# 6. After the automatic reboot, confirm
whoami
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, PDCEmulator
