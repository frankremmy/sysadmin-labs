# Lab 10 (SRV01): request a computer certificate from the CA using the built-in Machine template
Get-Certificate -Template Machine -CertStoreLocation Cert:\LocalMachine\My
Get-ChildItem Cert:\LocalMachine\My | Select-Object Subject, Issuer, NotAfter

# Everything the CA has issued
certutil -view -out "RequesterName,CertificateTemplate,NotAfter" csv
