# Run on DC01 and SRV01 (PowerShell as Administrator)
# Allows ICMP echo (ping) from inside the lab network only, not from the internet.

New-NetFirewallRule -DisplayName "Lab - allow ping from VCN" `
  -Protocol ICMPv4 -IcmpType 8 -Direction Inbound `
  -RemoteAddress 10.10.0.0/16 -Action Allow

# Confirm the private IP
ipconfig | findstr IPv4
