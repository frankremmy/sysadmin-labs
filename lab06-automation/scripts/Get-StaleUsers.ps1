# Report enabled users with no logon in N days (default 90) to CSV.
# LastLogonDate is based on lastLogonTimestamp, which replicates with a lag of up to ~14 days,
# so short thresholds give false positives.
# Usage: .\Get-StaleUsers.ps1 [-Days 90]
param([int]$Days = 90)
$cutoff = (Get-Date).AddDays(-$Days)
$stale = Get-ADUser -Filter 'Enabled -eq $true' -SearchBase 'OU=Users,OU=Corp,DC=corp,DC=lab' `
  -Properties LastLogonDate, whenCreated |
  Where-Object { -not $_.LastLogonDate -or $_.LastLogonDate -lt $cutoff } |
  Select-Object SamAccountName, Name, LastLogonDate, whenCreated
$out = "C:\Lab\reports\stale-users-$(Get-Date -Format yyyyMMdd).csv"
$stale | Export-Csv $out -NoTypeInformation
"$(@($stale).Count) enabled users with no logon in $Days days -> $out"
$stale | Format-Table -AutoSize
