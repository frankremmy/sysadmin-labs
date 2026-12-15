# Lab 9, step 5 (SRV01): read NPS's decisions. 6272 = granted, 6273 = denied (with a reason code)
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=6272,6273} -MaxEvents 2 |
  Format-List TimeCreated, Id, Message

# Reason codes seen in this lab:
#   16 = credentials mismatch (wrong user name or password)
#   65 = denied by the matching policy / dial-in setting; check "Network Policy Name" for which rule decided
