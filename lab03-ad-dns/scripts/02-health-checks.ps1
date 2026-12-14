# Lab 3, Part B1-B2: domain controller health and DNS
# Run on DC01.

dcdiag /q                                                   # prints only problems
nslookup -type=SRV _ldap._tcp.dc._msdcs.corp.lab            # how clients find a DC

# SYSVOL: both shares present, and DFSR event 4602 = SYSVOL initialised
net share | findstr /i "SYSVOL NETLOGON"
Get-WinEvent -LogName "DFS Replication" -MaxEvents 5 | Select-Object Id, TimeCreated, Message | Format-List

# DNS: the DC uses itself; everything outside corp.lab goes to Oracle's resolver
Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses
Add-DnsServerForwarder -IPAddress 169.254.169.254
Resolve-DnsName microsoft.com | Select-Object -First 2
