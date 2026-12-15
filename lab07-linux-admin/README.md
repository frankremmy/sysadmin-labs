# Lab 7: Linux server administration

**Goal:** take a fresh Ubuntu 24.04 server from "it boots" to "safe to leave running": patched, with automatic security updates, a named admin account with key-only SSH, root login off, the firewall understood, and logs I can read.

**Runs on:** LNX01 (Ubuntu 24.04 on Oracle Cloud, from [Lab 2](../lab02-oracle-setup/)) &nbsp;·&nbsp; **Time:** about 40 minutes

## 1. Patching

```
$ sudo apt update && sudo apt -y upgrade
0 upgraded, 0 newly installed, 0 to remove and 0 not upgraded.

$ cat /etc/apt/apt.conf.d/20auto-upgrades
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
*** System restart required ***
```

Fully patched, and automatic security updates are on. But a restart was **pending**: an earlier update had installed a new kernel, which isn't running until the server reboots. I rebooted, and the warning was gone at the next login.

## 2. A named admin account

```
sudo adduser --gecos "" frank
sudo usermod -aG sudo frank
sudo install -d -m 700 -o frank -g frank /home/frank/.ssh
sudo install -m 600 -o frank -g frank ~/.ssh/authorized_keys /home/frank/.ssh/authorized_keys
```

`install` creates the folder and copies the key with the right owner and permissions in one step. SSH refuses keys that other users can read.

![frank logs in with an SSH key](screenshots/lab07-frank-admin-ssh-key-login.png)

## 3. Hardening SSH

[`configs/01-hardening.conf`](configs/01-hardening.conf), placed in `/etc/ssh/sshd_config.d/`:

```
PasswordAuthentication no
PermitRootLogin no
MaxAuthTries 3
```

**The file name matters.** sshd uses the **first** value it reads for each setting, and drop-in files are read in alphabetical order. A `99-hardening.conf` would lose to Oracle's `50-cloud-init.conf`. So I validated the config, reloaded, and checked the settings sshd is **actually** using, not just what the file says:

```
$ sudo sshd -t && sudo systemctl reload ssh
$ sudo sshd -T | grep -Ei '^(passwordauthentication|permitrootlogin|maxauthtries)'
maxauthtries 3
permitrootlogin no
passwordauthentication no
```

I kept a second session open the whole time, so a mistake couldn't lock me out.

**Proof that passwords are refused**, from my laptop:

```
$ ssh -v -o PubkeyAuthentication=no frank@<LNX01>
debug1: Authentications that can continue: publickey
frank@<LNX01>: Permission denied (publickey).
```

## 4. Firewall: Oracle's way, not the tutorial way

Most Ubuntu guides say to use `ufw`. On Oracle's Ubuntu 24.04 image it isn't even installed:

```
$ sudo ufw status
sudo: ufw: command not found

$ sudo iptables -L INPUT -n --line-numbers
num  target     prot opt source               destination
1    ACCEPT     0    --  0.0.0.0/0            0.0.0.0/0            state RELATED,ESTABLISHED
2    ACCEPT     1    --  0.0.0.0/0            0.0.0.0/0
3    ACCEPT     0    --  0.0.0.0/0            0.0.0.0/0
4    ACCEPT     6    --  0.0.0.0/0            0.0.0.0/0            state NEW tcp dpt:22
5    REJECT     0    --  0.0.0.0/0            0.0.0.0/0            reject-with icmp-host-prohibited
```

Oracle ships the host firewall as iptables rules in `/etc/iptables/rules.v4`, and some of them protect the instance's connection to its boot volume. Their guidance is not to use ufw, so I left the rules as they are.

Reading the chain: replies to existing connections, ping (protocol 1) and loopback are allowed, then **SSH**, then **everything else is rejected**. Any new service (Zabbix's agent port in Lab 8, for example) needs its own rule here **and** in Oracle's security list, or it'll be blocked at one of the two.

## 5. Services and logs

```
$ systemctl status cron --no-pager
     Active: active (running) since Tue 2026-12-15 07:45:35 UTC

$ sudo journalctl -u ssh --since "-2h" --no-pager | tail
07:44:54 sshd: Connection closed by authenticating user frank <my-ip> port 61799 [preauth]
07:45:20 systemd: Stopping ssh.service - OpenBSD Secure Shell server...
-- Boot 0dc3229fd41b40a0a4e9d6230e4f383b --
07:50:21 sshd: Server listening on 0.0.0.0 port 22.
07:50:21 sshd: Accepted publickey for ubuntu from <my-ip> port 61825 ssh2: ED25519 SHA256:…
```

The journal tells the whole story: the refused password attempt (`[preauth]`), the reboot (the `-- Boot --` line), and the key-based login afterwards, with the key's fingerprint.

The disk and service health check for this server, scheduled with cron, is in [Lab 6](../lab06-automation/).

## What broke, and how I found it

### 1. The password test hung, then "Connection closed by UNKNOWN port 65535"

I ran the test **inside my SSH session on LNX01**, so the server was trying to reach its own public IP. Oracle's security list only allows port 22 from my home IP, so the connection hung until it gave up. "UNKNOWN port 65535" appears because, with a `ProxyCommand`, ssh can't see the real address it's talking to. Run from my laptop, it was refused instantly, with the right error.

### 2. "Could not resolve hostname lnx01"

The `lnx01` shortcut had never been added to my laptop's `~/.ssh/config`. Adding a host entry fixed it.

### 3. "Connection closed" straight after the reboot

I reconnected before the server had finished booting. `nc -vz <host> 22` showed when SSH was actually listening again.

## Takeaways

- After patching, check for a pending reboot. A kernel update isn't live until the server restarts.
- Named admin accounts, key-only SSH, no root login.
- Verify the configuration in effect (`sshd -T`), not just the file you edited.
- Keep a session open while changing SSH, so a mistake can't lock you out.
- Follow the platform's documentation over a generic tutorial: on Oracle's Ubuntu images that means iptables, not ufw.
