# Lab 6: PowerShell and Bash automation

**Goal:** script the repetitive admin work: a joiner, a leaver and a stale-account report in PowerShell for Active Directory, and a disk and service health check in Bash for Linux, scheduled with cron. Every script logs what it did.

**Runs on:** DC01 (PowerShell) and LNX01 (Bash), from [Labs 2–3](../) &nbsp;·&nbsp; **Time:** about 45 minutes

Scripts: [`scripts/`](scripts/)

## PowerShell: joiners, leavers and stale accounts

| Script | What it does |
|---|---|
| [`New-LabUser.ps1`](scripts/New-LabUser.ps1) | Creates the user in their department OU, adds them to the department group, forces a password change at first logon, and logs it. Refuses if the account already exists. Asks for the initial password at run time; it's never stored in the script. |
| [`Remove-LabUser.ps1`](scripts/Remove-LabUser.ps1) | **Disables** the account (doesn't delete it), removes its groups, moves it to a `Disabled` OU, and writes the leave date, ticket number and old groups into its description, so it can be restored if the person returns. |
| [`Get-StaleUsers.ps1`](scripts/Get-StaleUsers.ps1) | Exports enabled users with no logon in 90 days to a dated CSV. |

I tested them with a throwaway account:

```
PS> .\New-LabUser.ps1 -First Test -Last Joiner -Dept Finance
PS> .\Remove-LabUser.ps1 -Sam test.joiner -Ticket CHG-001
PS> Get-ADUser test.joiner -Properties Description | Select-Object Enabled, DistinguishedName, Description

Enabled DistinguishedName                                 Description
------- -----------------                                 -----------
  False CN=Test Joiner,OU=Disabled,OU=Corp,DC=corp,DC=lab Left 2026-12-15, ticket CHG-001, groups: GG-Finance

PS> Get-Content C:\Lab\logs\jml.log
2026-12-15T07:31:09 JOINER test.joiner dept=Finance by=Administrator
2026-12-15T07:31:09 LEAVER test.joiner ticket=CHG-001 removed=[GG-Finance] by=Administrator
```

The stale report found **18** of the 20 users. The two missing were the test users who had logged on to SRV01 that morning in [Lab 5](../lab05-group-policy/), so the report correctly excluded them:

```
PS> .\Get-StaleUsers.ps1
18 enabled users with no logon in 90 days -> C:\Lab\reports\stale-users-20261215.csv
```

**Why 90 days and not 7:** `LastLogonDate` comes from `lastLogonTimestamp`, which only replicates between domain controllers every couple of weeks. A short threshold flags people who logged on yesterday.

**What I'd change:** the log shows `by=Administrator`. The log is there to record who made each change, so day-to-day runs should use a named admin account (`frank.admin`), not the built-in Administrator.

## Bash: health check on Linux

[`health-check.sh`](scripts/health-check.sh) checks every real filesystem against a threshold (80% by default), checks that cron is running, and checks that SSH is **actually listening on port 22**, not just that its service reports "active". It appends timestamped results to `/var/log/health-check.log`, and cron runs it every 15 minutes ([`health-check.cron`](scripts/health-check.cron), installed as `/etc/cron.d/health-check`).

Normal run, then the same script with the threshold forced to 1% to prove the warning path works:

```
$ sudo /usr/local/bin/health-check.sh
2026-12-15T07:52:40+00:00 OK   disk / 7%
2026-12-15T07:52:40+00:00 OK   disk /boot 20%
2026-12-15T07:52:40+00:00 OK   disk /boot/efi 6%
2026-12-15T07:52:40+00:00 OK   service cron
2026-12-15T07:52:40+00:00 OK   ssh listening on 22

$ sudo THRESHOLD=1 /usr/local/bin/health-check.sh
2026-12-15T07:52:40+00:00 WARN disk / 7%
2026-12-15T07:52:40+00:00 WARN disk /boot 20%
2026-12-15T07:52:40+00:00 WARN disk /boot/efi 6%
2026-12-15T07:52:40+00:00 OK   service cron
2026-12-15T07:52:40+00:00 OK   ssh listening on 22
```

## Takeaways

- Anything done more than twice gets scripted, and every script logs who changed what, and when.
- Leavers are disabled and parked, not deleted, with enough recorded to reverse it.
- Passwords are prompted for at run time, never stored in scripts.
- Test the failure path, not just the happy path: a check that can't warn is no check.
- A service being "active" isn't proof it's answering. Check the port.
