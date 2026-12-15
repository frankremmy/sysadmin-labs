# Lab 9, step 1 (DC01, elevated): the group that is allowed on the "Wi-Fi"
New-ADGroup -Name "WiFi-Staff" -GroupScope Global -GroupCategory Security -Path "OU=Groups,OU=Corp,DC=corp,DC=lab"
Add-ADGroupMember -Identity "WiFi-Staff" -Members mark.galea
