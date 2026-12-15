# Lab 5: Group Policy

**Goal:** set a domain password policy, push a security baseline to servers, prove which policy wins when two conflict, lock down non-IT staff with security filtering, then break it on purpose the way it breaks in real life.

**Runs on:** DC01 (policies) and SRV01 (where they apply), from [Labs 2–4](../) &nbsp;·&nbsp; **Time:** about 2.5 hours

All commands are in [`scripts/`](scripts/). Every policy is created on DC01, because it has the Group Policy tools and SRV01 doesn't.

## Part A: Password policy and a server baseline

**Password policy:** 12 characters minimum, lockout after 5 failed attempts, for 15 minutes. It's set on the domain itself: a password policy linked to an OU has no effect on domain accounts.

**SEC - Server Baseline**, linked to `OU=Servers`, sets a logon banner and a 15-minute idle lock ([`scripts/01-…`](scripts/01-password-policy-and-server-baseline.ps1)).

On SRV01, `gpresult /r /scope computer` lists it under *Applied Group Policy Objects*, applied from `DC01.corp.lab`, and the registry shows `InactivityTimeoutSecs = 0x384` (900 seconds). Signing out and back in shows the banner before the desktop:

![Logon banner on SRV01](screenshots/lab05-partA-logon-banner.png)

## Part B: Which policy wins?

I linked a second policy at the **domain** level setting the idle lock to 600 seconds, then checked the value on SRV01 after each change ([`scripts/02-…`](scripts/02-precedence-test.ps1)):

| Setup | SRV01 value | Why |
|---|---|---|
| OU policy: 900, domain policy: 600 | `0x384` (900) | Policies apply **Local → Site → Domain → OU**, and the last one applied wins. The OU comes last. |
| Same, with the domain link **Enforced** | `0x258` (600) | Enforced beats everything below it, including Block Inheritance. |

![Enforced domain policy wins](screenshots/lab05-partB-enforced-domain-gpo-wins-0x258.png)

## Part C: Lock down non-IT staff

**USR - Staff Lockdown** blocks Control Panel and the command prompt. It's linked to the whole `Users` OU, then narrowed with **security filtering** so only GG-HR, GG-Finance and GG-Sales get *Apply* ([`scripts/03-…`](scripts/03-staff-lockdown.ps1)). Authenticated Users keeps *Read*: removing it entirely means computers can't read the policy at all, and it silently fails for everyone.

I tested by RDP into SRV01 as one user from each side:

| User | Control Panel and cmd | `gpresult /r /scope user` |
|---|---|---|
| mark.galea (Sales) | blocked | USR - Staff Lockdown **Applied** |
| maria.borg (IT) | open | USR - Staff Lockdown filtered out: **Denied (Security)** |

![Control Panel blocked for a Sales user](screenshots/lab05-partC-sales-user-control-panel-blocked.png)
![Command prompt disabled for a Sales user](screenshots/lab05-partC-sales-user-cmd-disabled.png)

## Part C4: Break it on purpose

I moved SRV01 from `OU=Servers` to the default `Computers` container and ran `gpupdate` ([`scripts/04-…`](scripts/04-break-and-fix.ps1)). **SEC - Server Baseline** vanished from the applied list.

```
COMPUTER SETTINGS
    CN=SRV01,CN=Computers,DC=corp,DC=lab
    Applied Group Policy Objects
        Default Domain Policy
```

That's the classic "the policy stopped working" ticket: nobody touched the policy, the computer moved. Moving it back restored the baseline.

## What broke, and how I found it

### 1. "Set-GPRegistryValue is not recognized"

Some policy commands went into my SRV01 window. The Group Policy module is installed on the DC, not on member servers. The policy still ended up correct once the commands ran on DC01, which the GPO's version number confirmed (`UserVersion: AD Version 2`, one per setting).

### 2. RDP as a test user failed with error 0x204

I assumed a permissions problem, but 0x204 means the connection never reached port 3389: a name or network problem. I was connecting from inside the lab using the wrong host name. Connecting to SRV01 by its correct address, with the user already in *Remote Desktop Users*, worked straight away.

### 3. The test policy was still enforced the next morning

The next day, `gpresult` still listed *TEST - Domain Timeout*. The clean-up hadn't run, so an enforced domain-wide policy was overriding the server baseline. I removed the link and the policy, and confirmed SRV01 was back to only:

```
Applied Group Policy Objects
    SEC - Server Baseline
    Default Domain Policy
```

**Lesson:** a test change isn't finished until the clean-up is verified.

## Takeaways

- Password and lockout policy belongs on the domain, not an OU.
- Precedence is L-S-D-OU, last one wins, and Enforced overrides it.
- With security filtering, remove *Apply* from Authenticated Users but keep *Read*.
- When a policy "stops working", run `gpresult` first. It's usually the object in the wrong OU, a security filter, or an Enforced policy higher up.
- Verify the clean-up, not just the change.
