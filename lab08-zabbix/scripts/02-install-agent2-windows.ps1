# Lab 8, Part B (DC01 and SRV01): Zabbix Agent 2, silent install
# Run in PowerShell as Administrator. Use -HostName DC01 on DC01, -HostName SRV01 on SRV01.
# The name must match the host name in the Zabbix web UI exactly.
param(
    [Parameter(Mandatory)] [string] $HostName,
    [string] $ZabbixServer = "10.10.10.30"
)

$msi = "$env:TEMP\zabbix_agent2.msi"
Invoke-WebRequest "https://cdn.zabbix.com/zabbix/binaries/stable/8.0/8.0.0/zabbix_agent2-8.0.0-windows-amd64-openssl.msi" -OutFile $msi
Start-Process msiexec -ArgumentList "/i `"$msi`" /qn SERVER=$ZabbixServer SERVERACTIVE=$ZabbixServer HOSTNAME=$HostName" -Wait

# Only the Zabbix server may talk to the agent
New-NetFirewallRule -DisplayName "Zabbix agent from LNX01" -Direction Inbound -Protocol TCP `
    -LocalPort 10050 -RemoteAddress $ZabbixServer -Action Allow

Get-Service "Zabbix Agent 2"

# Then, from LNX01:  zabbix_get -s <this server's IP> -k agent.ping   -> 1
