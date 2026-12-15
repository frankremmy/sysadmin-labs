# Lab 10: Microsoft Certificate Authority (AD CS)

**Goal:** run my own certificate authority inside the domain, so internal servers, Wi-Fi (RADIUS) and devices can get trusted certificates without buying them.

**Runs on:** SRV01 (the CA), joined to `corp.lab` &nbsp;·&nbsp; **Time:** about 40 minutes &nbsp;·&nbsp; **Status:** CA installed and issuing; auto-enrolment still to do

Commands: [`scripts/`](scripts/)

## What I built

An **Enterprise Root CA**, `CORP-SRV01-CA`: 2048-bit key, SHA-256, valid for 5 years. "Enterprise" means it's integrated with Active Directory. It publishes itself in AD, every domain member trusts it automatically, and it can issue certificates from templates.

![CA installed and responding](screenshots/lab10-enterprise-root-ca-installed.png)

`certutil -ping` reaches the CA's request interface, and `certutil -cainfo name` returns `CORP-SRV01-CA`.

## Issuing a certificate

I requested a computer certificate for SRV01 from the built-in **Machine** template:

```
PS> Get-Certificate -Template Machine -CertStoreLocation Cert:\LocalMachine\My
Status Certificate
------ -----------
Issued [Subject]...

PS> certutil -view -out "RequesterName,CertificateTemplate,NotAfter" csv
"Requester Name","Certificate Template","Certificate Expiration Date"
"CORP\SRV01$","EMPTY","12/15/2031 8:11 AM"
"CORP\SRV01$","Machine","12/15/2027 8:08 AM"
```

The first row is the CA's own certificate, valid 5 years. The second is the one it just issued to SRV01, valid 1 year.

## What broke, and how I found it

### 1. "A value for the attribute was not in the acceptable range of values"

The first install failed with `ERROR_DS_RANGE_CONSTRAINT`, which sounds like a bad setting. `whoami` showed the real cause: I was logged in as **`srv01\opc`**, a *local* account with no rights in Active Directory. An Enterprise CA writes its details into the forest-wide configuration, which needs **Enterprise Admins**. Logged in as `CORP\Administrator`, the same command worked. The error message pointed the wrong way; checking the identity found it.

### 2. "The LabComputer template does not exist"

For auto-enrolment I meant to duplicate the *Computer* template as *Lab Computer*, give Domain Computers the **Autoenroll** permission, and publish it. `Add-CATemplate` said it didn't exist: the duplicate had never been saved. `certutil -template | findstr LabComputer` is a quick check before publishing.

### 3. "Access is denied" creating the auto-enrolment GPO, as a Domain Admin

On a domain controller, a PowerShell window that isn't started with **Run as administrator** runs with the admin rights stripped out (UAC), even for a Domain Admin. The GPO commands need an elevated window.

Given the time I had, I proved the CA by issuing a certificate by hand. The finished auto-enrolment steps are in [`scripts/03-autoenrollment-next-steps.ps1`](scripts/03-autoenrollment-next-steps.ps1).

## What I'd do in production

- **Two tiers:** an **offline root CA**, kept switched off, that only signs a subordinate, plus an online **issuing CA**. If the issuing CA is compromised, the root can revoke it and you rebuild without re-trusting everything.
- **Publish the CRL and AIA over HTTP**, and monitor the CRL's expiry. Most PKI outages aren't the CA itself; they're an expired or unreachable revocation list, which makes every certificate check fail.
- **Auto-enrolment** through a v2 template with the Autoenroll permission, plus a GPO, so certificates renew themselves before they expire.

## Takeaways

- An Enterprise CA needs Enterprise Admins to install. Check `whoami` before trusting an odd error.
- A server hosting a CA can't simply be renamed or removed from the domain afterwards.
- "Access denied" as a Domain Admin on a DC usually means a non-elevated window.
- Watch the CRL, not just the CA.
