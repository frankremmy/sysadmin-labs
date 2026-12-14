# Lab 3: Active Directory and DNS

**Goal:** turn DC01 into the first domain controller of a new forest, `corp.lab`, check it's healthy, then build a realistic structure: OUs, groups, a named admin account, 20 users created from a CSV, and the AD Recycle Bin, tested with a real delete and restore.

**Runs on:** DC01 (Windows Server 2022, Oracle Cloud, from [Lab 2](../lab02-oracle-setup/)) &nbsp;·&nbsp; **Time:** about 2.5 hours

All commands are in [`scripts/`](scripts/), in the order I ran them.

## Part A: Promote DC01

1. Rename the server, give the built-in Administrator a password (promotion fails without one), and install the AD DS and DNS roles.

   ![Administrator password and roles installed](screenshots/lab03-partA-administrator-password-and-roles-installed.png)

   The static-IP warning is expected here: Oracle reserves 10.10.10.10 for DC01 at the platform level, so the address never changes. On physical hardware I'd set it statically inside Windows.

2. Create the forest with `Install-ADDSForest` ([`scripts/01-promote-dc01.ps1`](scripts/01-promote-dc01.ps1)) and let it reboot on its own.

   ![corp.lab created](screenshots/lab03-partA-promoted-corp-lab.png)

`Get-ADDomain` returns `corp.lab`, `CORP` and `DC01.corp.lab` as PDC Emulator: the domain exists and DC01 holds it.

## Part B: Health, structure and users

**Health checks** ([`scripts/02-health-checks.ps1`](scripts/02-health-checks.ps1)):
- the SRV record `_ldap._tcp.dc._msdcs.corp.lab` resolves to `dc01.corp.lab` on port 389, so clients can find the DC
- SYSVOL and NETLOGON are shared, and DFSR event **4602** confirms SYSVOL initialised
- the DC uses its own DNS (`127.0.0.1`), with a forwarder to Oracle's resolver for everything outside `corp.lab`

**Structure** ([`scripts/03-structure-and-users.ps1`](scripts/03-structure-and-users.ps1)):

```
corp.lab
└── Corp
    ├── Users
    │   ├── IT
    │   ├── HR
    │   ├── Finance
    │   └── Sales
    ├── Groups            GG-IT, GG-HR, GG-Finance, GG-Sales
    ├── Servers
    ├── Workstations
    ├── Service Accounts
    └── _Admin            frank.admin (Domain Admins)
```

- **A named admin account,** `frank.admin`, for day-to-day admin work, so nobody works as `Administrator`.
- **20 users from [`users.csv`](scripts/users.csv),** each placed in their department's OU and group. The script asks for the initial password at run time instead of storing it, forces a change at first logon, and logs every account it creates.

![Bulk user creation log](screenshots/lab03-partB-bulk-users-created-log.png)

**AD Recycle Bin**, then a restore test: I deleted `luca.ferri` and brought him back.

![Recycle Bin enabled](screenshots/lab03-partB-recycle-bin-enabled.png)
![Delete and restore test](screenshots/lab03-partB-recycle-bin-restore-test.png)

He came back enabled, in `OU=Sales`, with his group membership intact. Without the Recycle Bin, getting one user back means an authoritative restore from backup.

## What broke, and how I found it

### 1. The AD role was installed, but there was no domain

After installing the roles and restarting, I expected a domain controller. `Get-ADDomain` said otherwise:

![Get-ADDomain error before promotion](screenshots/lab03-partA-not-promoted-yet-get-addomain-error.png)

`Install-WindowsFeature` only installs the software. The forest is created by `Install-ADDSForest`, which I hadn't run; restarting the server doesn't do it. `Get-ADDomain` is a one-line check for whether a server really is a DC.

### 2. dcdiag reported two failed tests

`dcdiag /q` flagged **SystemLog** and **DFSREvent**. I read the events before reacting:
- **SystemLog:** two Oracle services, `cloudbase-init` and the Oracle Cloud Agent, had crashed during the reboots. That's cloud-platform noise, not AD. The test fails on any System log error in the last 24 hours.
- **DFSREvent:** normal on a brand-new DC while SYSVOL is first set up. The shares existed and event 4602 confirmed SYSVOL was healthy.

### 3. "Insufficient access rights" enabling the Recycle Bin

`Get-ADOptionalFeature` still listed *Recycle Bin Feature*, which looked like success, but the **EnabledScopes** column was blank. The feature object always exists; only a filled-in EnabledScopes means it's on.

The Recycle Bin is a forest-wide change, so it needs **Enterprise Admins**, a level above Domain Admins. The account I was using had neither. Signing in as the built-in `CORP\Administrator` (the only Enterprise Admin) fixed it.

## Takeaways

- Installing the AD DS role isn't the same as promoting a DC. `Get-ADDomain` tells you which one you have.
- Read what a dcdiag failure actually is before treating it as an outage.
- DNS is the foundation of AD: clients find DCs through SRV records.
- Separate named admin accounts. Enterprise Admins stays empty except for forest-level changes.
- Build users from a CSV with a script that logs each change, and never store passwords in the script.
- Store the DSRM password somewhere other than the DC: it's the way in when AD itself won't start.
