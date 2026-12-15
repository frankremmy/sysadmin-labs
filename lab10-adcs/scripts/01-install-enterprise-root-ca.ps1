# Lab 10 (SRV01): install an Enterprise Root CA
# Must run as a member of Enterprise Admins (e.g. CORP\Administrator), in an elevated window.
# Check first:
whoami
whoami /groups | findstr /i "Enterprise"

Install-WindowsFeature ADCS-Cert-Authority -IncludeManagementTools
Install-AdcsCertificationAuthority -CAType EnterpriseRootCA -CACommonName "CORP-SRV01-CA" `
  -KeyLength 2048 -HashAlgorithmName SHA256 -ValidityPeriod Years -ValidityPeriodUnits 5 -Force

certutil -ping           # "ICertRequest2 interface is alive"
certutil -cainfo name    # CORP-SRV01-CA
Get-CATemplate           # templates this CA will issue

# Note: once a CA is installed, the server can't be renamed or leave the domain without breaking it.
