# Sysadmin labs

Hands-on labs building a small company network from scratch: networking, Windows Server and Active Directory, Group Policy, Linux, monitoring, certificates, RADIUS, backup and disaster recovery. Each lab has its configs, screenshots and an honest account of what broke and how I fixed it.

Built with free tools: Cisco Packet Tracer, Oracle Cloud (trial credit and Always Free tier) and open-source software.

## Architecture

![corp.lab lab architecture: admin Mac, Oracle Cloud servers DC01, SRV01 and LNX01, and the Packet Tracer branch network](docs/architecture.png)

The cloud side is the "Malta site" in Oracle Cloud (DC01, SRV01, LNX01 on 10.10.10.0/24), plus a "Madrid site" in a private subnet (LNX02, a Zabbix proxy with no public IP). The branch network is simulated in Packet Tracer. Everything is managed from my Mac over SSH and RDP, restricted to my IP.

## Labs

| # | Lab | What it covers | Status |
|---|---|---|---|
| 1 | [Network basics](lab01-network-basics/) | VLANs, trunking, router-on-a-stick, DHCP, DHCP relay, DNS | Done |
| 2 | [Cloud lab setup](lab02-oracle-setup/) | Oracle Cloud VCN, security lists, Windows and Linux servers, SSH troubleshooting | Done |
| 3 | [Active Directory and DNS](lab03-ad-dns/) | New forest, DC health checks, OUs, groups, bulk users from CSV, AD Recycle Bin | Done |
| 4 | [Domain join](lab04-domain-join/) | DNS for clients, joining a member server into the right OU | Join done; DHCP next |
| 5 | [Group Policy](lab05-group-policy/) | Password policy, server baseline, L-S-D-OU order, Enforced links, security filtering | Done |
| 6 | [PowerShell and Bash automation](lab06-automation/) | Joiner, leaver and stale-account scripts for AD; Bash health check on cron | Done |
| 7 | [Linux server administration](lab07-linux-admin/) | Patching and reboots, named sudo admin, SSH hardening, iptables on Oracle Cloud, journald | Done |
| 8 | [Monitoring with Zabbix](lab08-zabbix/) | Zabbix 8.0 server, Windows agents, triggers, alerting, noise tuning with host macros, a proxy for a remote site | Done |
| 9 | [RADIUS with NPS](lab09-radius-nps/) | NPS, RADIUS client, group-based network policy, radtest, reading 6272/6273 reason codes | Done |
| 10 | [Microsoft CA (AD CS)](lab10-adcs/) | Enterprise Root CA, issuing a machine certificate, Enterprise Admins and UAC gotchas | CA done; auto-enrolment next |
| 11 | [LXD and LVM](lab11-lxd-lvm/) | LXD containers, limits, snapshots, images; container networking behind iptables; extending an LVM volume online; server deployed with Terraform | Done |
