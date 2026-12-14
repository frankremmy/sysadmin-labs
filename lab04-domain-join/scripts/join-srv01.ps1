# Lab 4: join SRV01 to corp.lab, straight into the Servers OU
# Run on SRV01 (PowerShell as Administrator) unless marked otherwise.

# 1. Point DNS at the DC, then prove the client can find it
$a = (Get-NetAdapter | Where-Object Status -eq 'Up').InterfaceAlias
Set-DnsClientServerAddress -InterfaceAlias $a -ServerAddresses 10.10.10.10
nslookup -type=SRV _ldap._tcp.dc._msdcs.corp.lab      # must return dc01.corp.lab

# 2. Check current state (Oracle had already named the instance SRV01, so no -NewName)
(Get-CimInstance Win32_ComputerSystem) | Select-Object Name, Domain, PartOfDomain

# 3. Join, placing the computer object in the right OU, and reboot
Add-Computer -DomainName corp.lab -OUPath "OU=Servers,OU=Corp,DC=corp,DC=lab" `
  -Credential CORP\frank.admin -Restart

# 4. Verify (on DC01)
#    Get-ADComputer SRV01 | Select-Object Name, DistinguishedName

# If the join says "The user name or password is incorrect", check the account on DC01:
#    Get-ADUser frank.admin -Properties PasswordLastSet, LockedOut, BadLogonCount, LastBadPasswordAttempt |
#      Select-Object PasswordLastSet, LockedOut, BadLogonCount, LastBadPasswordAttempt
# Reset if needed (on DC01, which has the AD module):
#    Set-ADAccountPassword -Identity frank.admin -Reset -NewPassword (Read-Host -AsSecureString "New password")
#    Unlock-ADAccount -Identity frank.admin
