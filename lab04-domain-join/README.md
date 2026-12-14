# Lab 4: Joining a server to the domain

**Goal:** make SRV01 a member of `corp.lab`, placed straight into the Servers OU so the right Group Policy applies from its first boot.

**Runs on:** SRV01 and DC01 (from [Lab 2](../lab02-oracle-setup/) and [Lab 3](../lab03-ad-dns/)) &nbsp;·&nbsp; **Time:** about 1 hour &nbsp;·&nbsp; **Status:** the domain join is done; DHCP scope and failover come next

Commands: [`scripts/join-srv01.ps1`](scripts/join-srv01.ps1).

## Steps

1. **Point SRV01's DNS at DC01 and prove it can find the domain** before trying to join. Clients find domain controllers through SRV records, so this is the check that matters.

   ![SRV01 finds the DC through DNS](screenshots/lab04-srv01-dns-points-to-dc01-srv-lookup.png)

   The odd "Server: dc01.sub…oraclevcn.com" line is Oracle's own name for 10.10.10.10.

2. **Join** with `Add-Computer`, passing `-OUPath` so the computer object lands in `OU=Servers` instead of the default `Computers` container, where no server policies apply.

3. **Verify from both sides.**

   ![SRV01 computer object in the Servers OU](screenshots/lab04-srv01-computer-object-in-servers-ou.png)
   ![SRV01 is part of corp.lab](screenshots/lab04-srv01-joined-corp-lab.png)

## What broke, and how I found it

### 1. "The new name is the same as the current name"

My first `Add-Computer` included `-NewName SRV01`. Oracle had already named the instance SRV01, so the cmdlet refused to "rename" it and skipped the whole operation, join included. I checked `PartOfDomain` (still `False`) and re-ran without `-NewName`.

### 2. "The user name or password is incorrect"

I had forgotten `frank.admin`'s password and reset it. The join still failed. Instead of guessing, I checked the account on the DC:

```
PasswordLastSet       LockedOut BadLogonCount LastBadPasswordAttempt
---------------       --------- ------------- ----------------------
12/14/2026 2:35:08 PM     False             1 12/14/2026 2:46:22 PM
```

The reset had worked, and there was exactly one bad attempt: the failed join. So the account was fine and that password entry was mistyped, most likely a symbol mapped differently over RDP from a Mac keyboard. The next attempt went through.

### 3. "Set-ADAccountPassword is not recognized"

The AD cmdlets are only installed where the AD tools are, and the DC has them by default. I had typed the reset into my SRV01 window instead of DC01's. `hostname` before anything important, and clearly named RDP connections, stop that happening.

### 4. Checking the wrong machine

My first "SRV01 is joined" check came back with `Name: DC01`. It was run in the DC01 window again. It proved `frank.admin` could log in, but not that SRV01 had joined, so I re-ran it on SRV01.

![frank.admin on DC01](screenshots/lab04-frank-admin-login-on-dc01.png)

## Takeaways

- Before any domain join, check the client resolves the DC's SRV records. Most failed joins are DNS.
- Join straight into the right OU, so the right policies apply from the first boot.
- For a "wrong password", look at the account on the DC (password last set, bad logon count, locked out) before resetting again.
- With several servers open, confirm which one you're on before you run anything.
