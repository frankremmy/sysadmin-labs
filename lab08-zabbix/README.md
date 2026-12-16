# Lab 8: Monitoring with Zabbix

**Goal:** one place that watches every server, raises a problem when something breaks, tells someone, and confirms when it's fixed. Then extend it to a second site through a proxy.

**Runs on:** LNX01 (Zabbix server 8.0 LTS), agents on DC01 and SRV01, and LNX02 as a proxy for a pretend Madrid office &nbsp;·&nbsp; **Time:** about 2.5 hours

Commands: [`scripts/`](scripts/) and [`configs/`](configs/). The database password is shown as `<db-password>`.

## How it fits together

```
 Malta site, 10.10.10.0/24                              "Madrid" site, 10.10.20.0/24 (no public IP)

 DC01   Agent 2 :10050  <---- polled ----+               LNX02
 SRV01  Agent 2 :10050  <---- polled ----+               Zabbix proxy (SQLite) + Agent 2
                                         |               collects locally, then pushes
                          LNX01  Zabbix server  <--- TCP 10051 ---  (active proxy)
                                 MySQL, web UI :80
                                 alerts -> /var/log/zabbix/alerts.log

 Mac:  ssh -L 8080:localhost:80 lnx01   ->   http://localhost:8080/zabbix
```

The web UI is reached through an SSH tunnel, so no new port was opened to the internet. Agents only accept connections from the Zabbix server's IP.

## Steps

1. **Zabbix server 8.0 LTS on LNX01** with MySQL and Apache. Created the `zabbix` database and imported the schema (230 tables), then ran the web setup wizard.
2. **Zabbix Agent 2 on DC01 and SRV01**, silent MSI install, with a Windows Firewall rule allowing TCP 10050 **only from 10.10.10.30**. Checked each one from LNX01 before touching the UI:
   ```
   $ zabbix_get -s 10.10.10.10 -k agent.ping
   1
   ```
   On LNX01 I opened 10051 in iptables for 10.10.0.0/16 only, for active checks and the proxy.
3. **Hosts with the "Windows by Zabbix agent" template.** It brings about 150 items and 80 triggers per host, including the three I wanted:
   - disk space: warning at 80% used, high at 90%
   - a service set to automatic that isn't running, for example DNS on the DC
   - the agent stops answering
4. **Alerting.** A *Script* media type that appends to `/var/log/zabbix/alerts.log`, standing in for email or Teams so no mail server was needed. Admin gets that media, and the default *Report problems to Zabbix administrators* action is enabled.
5. **End-to-end test:** stopped DNS on DC01 on purpose, then started it again.
6. **Tuned the noise** from Oracle's own agents (below).
7. **Proxy for a second site.** LNX02 in the private subnet with no public IP, reached over SSH through LNX01 as a jump host ([`configs/ssh-config-lnx02.txt`](configs/ssh-config-lnx02.txt)). It runs an **active** Zabbix proxy with SQLite and monitors itself, so the "Madrid" data travels to the server over one outbound connection.

![Hosts list: all agents green](screenshots/lab08-hosts-list-zbx-green.png)
![The DNS trigger that came with the template](screenshots/lab08-dc01-trigger-dns-service.png)
![Script media type writing to a log file](screenshots/lab08-media-type-log-file-script.png)

## Result

| Test | What happened |
|---|---|
| `Stop-Service DNS` on DC01 | Problem raised at 00:23:32, severity Average, alert written to the log |
| `Start-Service DNS` | Resolved at 00:27:32 (4 minutes), recovery alert written |
| Madrid-proxy | Online, last seen 3s ago, carrying LNX02's 83 items |
| Overall | 4 hosts available: Zabbix server, DC01, SRV01, LNX02 |

The alert log, problem then recovery (log times are UTC, an hour behind Malta):

```
2026-12-15T23:23:32+00:00 | to=it-team | Problem: Windows: "DNS" (DNS Server) is not running (startup type automatic) | ...
Host: DC01
Severity: Average
Operational data: Stopped (6), 1 day, 12:20:20

2026-12-15T23:27:32+00:00 | to=it-team | Resolved in 4m 0s: Windows: "DNS" (DNS Server) is not running (startup type automatic) | ...
```

![Problem raised](screenshots/lab08-dns-stopped-problem-raised.png)
![Alert in the log](screenshots/lab08-alerts-log-problem.png)
![Resolved](screenshots/lab08-dns-started-problem-resolved.png)
![Recovery in the log](screenshots/lab08-alerts-log-recovery.png)
![Madrid-proxy online](screenshots/lab08-madrid-proxy-online.png)
![Dashboard with LNX02 reporting through the proxy](screenshots/lab08-dashboard-four-hosts-lnx02-annotated.png)

## What broke, and how I found it

### Zabbix 8.0 refused to start on MySQL 8.0

The service sat in "activating", and the server log said exactly why:

```
Unable to start Zabbix server due to unsupported MySQL database version (8.0.46).
Must be at least (8.4.0).
```

Ubuntu 24.04 ships MySQL 8.0, and Zabbix 8.0 wants 8.4 or later. For the lab I set `AllowUnsupportedDBVersions=1`, which the log itself suggests. In production I wouldn't: I'd check the database support matrix before choosing versions, then run MySQL 8.4 LTS or pick Zabbix 7.0 LTS.

### The database step ran twice

The second run failed with `Can't create database 'zabbix'; database exists` and `Table 'role' already exists`. A schema import isn't safe to repeat, so I dropped the database, imported once, and confirmed the table count (230).

### The SSH tunnel went nowhere

`ssh -L 8080:localhost:80 lnx01` tried to reach **127.0.1.1** and was refused. I'd typed it in a terminal that was already logged in to LNX01, so LNX01 was trying to SSH to itself. A tunnel has to start on the client, my Mac.

### SRV01 timed out

`zabbix_get` returned `1` for DC01 but timed out for SRV01. On SRV01, `Get-Service "Zabbix Agent 2"` and `Get-NetFirewallRule` both found nothing: I'd only installed the agent on DC01. A **timeout** means nothing answered, either a firewall drop or no listener, which is different from **connection refused**. Installing the agent and the rule fixed it.

### Alerts didn't fire for problems that already existed

After enabling the action, the log stayed empty. Zabbix actions run when a problem **starts**; they don't go back and alert on problems that were already open. A fresh test event (stopping DNS) proved the chain end to end.

### False alarms from the cloud image

As soon as the Windows hosts came in, they reported `cloudbase-init` not running, and DC01 also reported `wlp-agent`. These are Oracle's agents: set to start automatically, they do their job at boot and then stop. That's correct behaviour, not an outage. I excluded `cloudbase-init` on each host by overriding the `{$SERVICE.NAME.NOT_MATCHES}` macro instead of editing the template ([details](configs/host-macro-service-exclusions.md)), then re-ran service discovery, and the problem cleared.

![Host macro override excluding cloudbase-init](screenshots/lab08-srv01-macro-exclude-cloudbase-init.png)

## Takeaways

- **Start from templates, tune per host with macros.** A template update won't wipe out a host-level macro.
- **Test alerting by breaking something on purpose,** and check all three steps: problem raised, someone told, recovery sent.
- **Proxies for remote sites.** The proxy collects locally, buffers if the link drops, and makes one outbound connection to the server. The remote site doesn't have to accept anything from outside.
- **Lab shortcuts I'd change in production:**
  - a supported database instead of the version override
  - real notifications (email, Teams or a webhook) instead of a log file
  - PSK or certificate encryption between agents, proxy and server, instead of plain text
  - the web UI on HTTPS behind SSO, not just a tunnel

**Interview line:** "I use Zabbix proxies for remote sites, so each site collects its own data and sends it on even if the link is slow. And I tune noisy triggers with host macros rather than editing templates."
