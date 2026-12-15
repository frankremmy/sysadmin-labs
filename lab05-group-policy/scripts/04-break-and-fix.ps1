# Lab 5, Part C4: "the policy stopped working" - caused by moving the computer, not the policy
# Run on DC01; check on SRV01 with: gpupdate /force ; gpresult /r /scope computer

# Break: move SRV01 out of the Servers OU
Get-ADComputer SRV01 | Move-ADObject -TargetPath "CN=Computers,DC=corp,DC=lab"
# gpresult on SRV01: SEC - Server Baseline is gone from the applied list

# Fix: move it back
Get-ADComputer SRV01 | Move-ADObject -TargetPath "OU=Servers,OU=Corp,DC=corp,DC=lab"
# gpresult on SRV01: SEC - Server Baseline and Default Domain Policy only
