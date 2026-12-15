# Lab 9: RADIUS with NPS

**Goal:** stand up Microsoft's RADIUS server (NPS) so a network device, like a switch or Wi-Fi controller, can ask Active Directory "should this user get on?" and get a yes or no based on group membership.

**Runs on:** SRV01 (NPS), DC01 (the group), and LNX01 acting as the network device &nbsp;·&nbsp; **Time:** about 45 minutes

Commands: [`scripts/`](scripts/). Passwords and the shared secret are shown as `<test-password>` and `<shared-secret>`.

## How it fits together

```
 LNX01 (plays the switch)                SRV01 (NPS)                         DC01 (AD)
 radtest mark.galea ...  --- UDP 1812 --->  Is the client known? (shared secret)
                                            Check the password  ------------>  corp.lab
                                            Match a network policy
                         <-- Accept / Reject  Log event 6272 / 6273
```

## Steps

1. **A group for who's allowed** (DC01): `WiFi-Staff`, containing `mark.galea` from Sales.
2. **Install NPS on SRV01** and **register it in AD**. Registering puts SRV01 in *RAS and IAS Servers*, so it can read users' dial-in settings.
3. **Add the RADIUS client:** LNX01 at 10.10.10.30, with a shared secret. In real life this would be a switch, Wi-Fi controller or VPN.
4. **Turn on NPS auditing**, so every decision lands in the Security log as event **6272** (granted) or **6273** (denied).
5. **Network policy** in `nps.msc`, *Lab - WiFi-Staff*:
   - Condition: Windows Groups = `CORP\WiFi-Staff`
   - Access granted
   - Authentication: **PAP only**, the method `radtest` uses. MS-CHAP v1 and v2 unticked, and "allow without authentication" unticked.
   - Processing order **1**, above the two built-in deny policies

![Condition: the WiFi-Staff group](screenshots/lab09-policy-condition-wifi-staff-group.png)
![Authentication methods: PAP only, for this test](screenshots/lab09-policy-auth-methods-pap-only.png)
![Network policies in processing order](screenshots/lab09-network-policies-order.png)

## Result

From LNX01:

```
$ radtest mark.galea '<test-password>' 10.10.10.20 0 '<shared-secret>'
Received Access-Accept Id 80 from 10.10.10.20:1812 to 10.10.10.30:42992 length 96
	Framed-Protocol = PPP
	Service-Type = Framed-User

$ radtest maria.borg '<test-password>' 10.10.10.20 0 '<shared-secret>'
Received Access-Reject Id 201 from 10.10.10.20:1812 to 10.10.10.30:51496 length 38
```

On SRV01, the events say which rule made each decision:

| User | Event | Network Policy Name | Reason |
|---|---|---|---|
| mark.galea (Sales, in WiFi-Staff) | **6272** granted | Lab - WiFi-Staff | |
| maria.borg (IT, not in WiFi-Staff) | **6273** denied | Connections to other access servers | 65 |

Maria didn't match my policy, so she fell through to the **built-in catch-all deny** at the bottom of the list. Reason 65's text talks about the user's dial-in tab, which is misleading here. The **Network Policy Name** field is the line that tells you which rule decided.

The attributes on the Accept (`Service-Type = Framed-User`) are what NPS hands the switch along with the "yes". A real switch uses attributes like these to put the user on the right VLAN.

## What broke, and how I found it

### Both users rejected: reason code 16

My first tests rejected **both** users, including mark, who should have been let in. The radtest output showed why:

```
User-Password = "<mark-password>"
```

I had sent a placeholder from my notes as the password, twice. NPS's event said so precisely:

```
Reason Code: 16
Reason: Authentication failed due to a user credentials mismatch.
Network Policy Name: -
```

That one event ruled out everything else. A reply came back, so the network path and firewall were fine. The client was recognised as *LNX01-test-switch*, so the shared secret was right (a wrong secret gets **no reply at all**). And no policy was evaluated, because authentication failed before NPS got that far. I reset both test accounts to a known password, and the next run gave Accept and Reject as designed.

Each of those failed attempts also counted towards the 5-try account lockout from [Lab 5](../lab05-group-policy/), so I unlocked both accounts when resetting.

## Takeaways

- NPS checks things in order: **known client → valid credentials → matching policy**. The event shows which stage failed.
- Read **Reason Code** and **Network Policy Name** together. 16 means the credentials; a catch-all policy name means no policy of yours matched.
- No reply at all means the network or the shared secret. An Access-Reject means NPS is working and said no.
- **PAP was for this test only.** In production I'd use PEAP-MSCHAPv2 with a server certificate from the CA ([Lab 10](../lab10-adcs/)), or EAP-TLS, where every device also has a certificate. That's a big reason companies run their own CA.
