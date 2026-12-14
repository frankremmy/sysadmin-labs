# Lab 2: Cloud lab setup on Oracle Cloud

**Goal:** build the network and servers the rest of the series runs on: a private cloud network with locked-down admin access, two Windows Server 2022 machines and one Ubuntu server, all able to talk to each other on fixed private IPs.

**Tools:** Oracle Cloud Infrastructure (trial credit and Always Free tier), Windows App (RDP) and Terminal on a Mac &nbsp;·&nbsp; **Time:** about 3 hours, including the detours below

## Why Oracle Cloud and not VMs on my Mac

My Mac has an Apple Silicon (ARM) chip. Windows Server has no ARM version, so running it locally would mean slow x86 emulation. Instead, the Windows servers run on Oracle's AMD shapes using the trial credit, and the Linux server is meant to run on the Always Free Ampere (ARM) tier.

## What I built

| Host | Role | OS | Shape | Private IP |
|---|---|---|---|---|
| DC01 | Domain controller, DNS, DHCP | Windows Server 2022 | E5.Flex, 1 OCPU, 16 GB | 10.10.10.10 |
| SRV01 | Member server (CA, NPS, Veeam later) | Windows Server 2022 | E5.Flex, 1 OCPU, 16 GB | 10.10.10.20 |
| LNX01 | Zabbix server, storage | Ubuntu 24.04 | E5.Flex, 1 OCPU, 12 GB (temporary, see below) | 10.10.10.30 |

- **Region:** Italy North (Turin), close to Malta for low-latency RDP
- **VCN:** `10.10.0.0/16`, with a public subnet `10.10.10.0/24` and a private subnet `10.10.20.0/24` held back for a second "site" later
- **Inventory:** [`configs/lab-inventory.md`](configs/lab-inventory.md), kept as I went, with a change log

Every server gets a fixed private IP at creation. Active Directory, DNS and monitoring all depend on servers staying at known addresses.

## Steps

1. **Budget alert** at $50 before creating anything.

   ![Budget alert](screenshots/lab02-partA-budget-alert-50.png)

2. **Network** with the VCN wizard (*Create VCN with Internet Connectivity*), which builds the subnets, internet gateway, NAT gateway and route tables.
3. **Security list** that only allows admin access from my own IP, plus all traffic between the servers inside the VCN:

   | Source | Protocol | Port | Purpose |
   |---|---|---|---|
   | my home IP /32 | TCP | 22 | SSH |
   | my home IP /32 | TCP | 3389 | RDP |
   | 10.10.0.0/16 | All | | servers talk privately |

   ![Security list rules](screenshots/lab02-partC-security-list-fixed.png)

4. **LNX01** with an SSH key pair generated on the Mac (`ssh-keygen -t ed25519`), public subnet and a manually assigned private IP.

   ![Fixed private IP](screenshots/lab02-partD-lnx01-ip-assignment.png)
   ![LNX01 VNIC details](screenshots/lab02-partD-lnx01-vnic-details.png)

5. **DC01 and SRV01** from the Windows Server 2022 Standard image.

   ![DC01 running](screenshots/lab02-partE-dc01-running.png)
   ![SRV01 running](screenshots/lab02-partE-srv01-running.png)

6. **Log in:** RDP to both Windows servers and SSH to LNX01.

   ![RDP to Windows Server](screenshots/lab02-partF-rdp-windows-desktop.png)
   ![SSH to LNX01](screenshots/lab02-partF-lnx01-ssh-logged-in.png)

7. **Allow ping inside the lab only.** Windows blocks ICMP by default, so I added a rule limited to `10.10.0.0/16` ([`configs/windows-allow-ping.ps1`](configs/windows-allow-ping.ps1)).

   ![DC01 IP and ping rule](screenshots/lab02-partG-dc01-ip-and-ping-rule.png)
   ![SRV01 IP and ping rule](screenshots/lab02-partG-srv01-ip-and-ping-rule.png)

## What broke, and how I found it

### 1. The network wasn't the range I typed

The VCN came out as `10.0.0.0/16`, the wizard's default, instead of `10.10.0.0/16`. My rule allowing `10.10.0.0/16` would have matched nothing, and the servers couldn't have talked to each other. The SSH rule had also gone missing while I edited the list.

![VCN created with the default range](screenshots/lab02-partC-vcn-created-wrong-cidr.png)
![First attempt at the security list](screenshots/lab02-partC-security-list-first-attempt.png)

**Fix:** nothing was built on it yet, so I deleted the VCN, re-ran the wizard clearing each box before typing, and checked the review page before clicking Create. In the corrected security list, Oracle's default ICMP rule shows `10.10.0.0/16` as its source, which confirms the new range.

### 2. "Invalid ssh public key type: The"

Oracle rejected my uploaded key. A real public key starts with `ssh-ed25519 AAAA...`, but the file started with the word "The", and at 433 bytes it was about four times too big. It held some other text, not the key.

**Fix:** regenerated the key and pasted it straight from the clipboard (`cat ~/.ssh/oci_lab.pub | pbcopy`) instead of uploading a file.

### 3. No free ARM capacity in Turin

> Out of capacity for shape VM.Standard.A1.Flex in availability domain AD-1.

Turin has a single availability domain, so there was nowhere else to try. The Always Free AMD micro shape isn't offered there either.

**Fix:** LNX01 runs on a small E5.Flex for now, paid from the trial credit. When A1 capacity frees up, I'll recreate it on the free tier at the same IP, 10.10.10.30, and nothing else will need to change.

![LNX01 on the E5 fallback](screenshots/lab02-partD-lnx01-running-e5-fallback.png)

### 4. SSH timed out, but the port was open

`ssh` to LNX01 timed out every time. I worked through it layer by layer:

| Check | Result | Rules out |
|---|---|---|
| `curl ifconfig.me` (several services) | same IP every time | my IP changing, so the firewall rule matched |
| `nc -vz <ip> 22`, five times | succeeded every time | Oracle's security list and routing |
| `nc <ip> 22` | `SSH-2.0-OpenSSH_9.6p1 Ubuntu` banner | the server; sshd was up and answering |
| `ssh -v` | stuck at the TCP connect | anything to do with the key |
| Homebrew `ssh` and Apple's `/usr/bin/ssh` | both timed out | one broken binary |

The network path was fine and only the `ssh` program was being dropped, which pointed at something on the Mac filtering per application. **System Settings → Network → Filters** showed NordVPN's transparent-proxy filter.

**Workaround:** send ssh through `nc`, which the filter allowed:

```
ssh -o ProxyCommand="nc %h %p" -i ~/.ssh/oci_lab ubuntu@<LNX01-public-IP>
```

I saved it as a host entry so plain `ssh lnx01` works ([`configs/ssh-config-snippet.txt`](configs/ssh-config-snippet.txt)).

### 5. "Identity file /home/ubuntu/.ssh/oci_lab not accessible"

I ran the ssh command while still logged in to LNX01, so `~` meant the server's home folder, not my Mac's. Check the prompt before typing: `ubuntu@lnx01:~$` is the server, `frankremmy@...MacBook-Pro ~ %` is the Mac.

## Result

All three servers reach each other on their private IPs.

![LNX01 pings DC01](screenshots/lab02-partG-lnx01-ping-dc01.png)
![DC01 pings SRV01 and LNX01](screenshots/lab02-partG-dc01-ping-srv01-and-lnx01.png)

The TTL values identify each OS: Windows replies start at **128** and Linux at **64**. With all three in one subnet there's no router in between to decrement them, unlike Lab 1's 127.

## Takeaways

- Check the review page. Wizards keep defaults you didn't mean to keep.
- Admin ports open to my IP only. In production they'd sit behind a VPN or bastion host.
- Fixed private IPs for servers, decided before they're built.
- When something times out, prove each layer separately: IP, firewall, route, service, client. Here the fault was on my own laptop.
- Have a plan B when the cloud has no capacity.
