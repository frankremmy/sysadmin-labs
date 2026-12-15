# Lab 9, step 2 (SRV01 as CORP\Administrator, elevated): install NPS and add the RADIUS client
Install-WindowsFeature NPAS -IncludeManagementTools

# Register NPS in AD: adds SRV01 to "RAS and IAS Servers" so it can read users' dial-in properties
netsh ras add registeredserver corp.lab SRV01

# LNX01 plays the switch / Wi-Fi controller. The shared secret proves the client is genuine.
New-NpsRadiusClient -Name "LNX01-test-switch" -Address 10.10.10.30 -SharedSecret "<shared-secret>"

# Log every NPS decision (events 6272 granted / 6273 denied) to the Security log
auditpol /set /subcategory:"Network Policy Server" /success:enable /failure:enable

# Role install opens UDP 1812/1813 in Windows Firewall
Get-NetFirewallRule -DisplayGroup "Network Policy Server" | Select-Object DisplayName, Enabled

# Step 3, the network policy, is created in nps.msc (see README).
