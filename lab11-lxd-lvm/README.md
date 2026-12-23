# Lab 11: LXD containers and LVM storage

**Goal:** learn the basics of LXD (instances, limits, snapshots, images, security) and LVM (volumes that grow while mounted), and work through the network and storage faults that come up on the way.

**Runs on:** LXD01, a temporary Ubuntu 24.04 server in the public subnet from [Lab 2](../lab02-oracle-setup/), destroyed afterwards &nbsp;·&nbsp; **Time:** about an hour

## 1. The server, from code

Oracle Resource Manager runs Terraform, much as CloudFormation runs templates on AWS. The stack in [`terraform/`](terraform/) adds one server to the existing network, and [`cloud-init.yaml`](terraform/cloud-init.yaml) updates it and installs LXD on first boot. **Destroy** removed the server and its disk at the end.

```
$ cloud-init status --wait
status: done
$ snap list lxd
lxd   6.10.3-294ca4a  41632  6/stable  canonical✓  -
```

## 2. Instances, limits and snapshots

| Test | Result |
|---|---|
| `limits.memory=512MiB` | `free -m` inside the container shows 512 MB in total |
| Snapshot, delete `/usr/bin/bash`, run `bash` | `Error: Command not found` |
| `lxc restore first clean`, run `bash` again | Works |

## 3. Images

I installed nginx in the container, took a snapshot, published it as an image and launched a second container from it. nginx was already running in the copy:

```
$ lxc publish first/with-nginx --alias my-nginx
$ lxc launch my-nginx web1
$ lxc exec web1 -- systemctl is-active nginx
active
$ lxc exec web1 -- curl -sI localhost
HTTP/1.1 200 OK
```

## 4. Who is root in the container?

```
$ lxc exec first -- cat /proc/self/uid_map
         0    1000000 1000000000
```

User 0 inside the container is user 1000000 on the host, so container root has no root rights on the server. `security.privileged=true` would remove that protection.

## 5. LVM: grow a full volume while it's mounted

Commands: [`scripts/02-lvm-practice.md`](scripts/02-lvm-practice.md). I filled an 800 MB volume until writes failed:

![The volume is full](screenshots/lab11-lvm-volume-full.png)

The first attempt to extend it was refused, because the volume group had only 220 MB free:

```
Insufficient free space: 200 extents needed, but only 55 available
```

Adding the second disk to the group fixed that. The volume went from 800 MB to 1.56 GB without unmounting it, and use fell from 100% to 52%:

![Extended while mounted](screenshots/lab11-lvm-extended-online.png)

## What broke, and how I found it

### 1. The container had IPv6 but no IPv4

`lxc list` showed no IPv4 address, although `lxdbr0` was set up with `10.255.77.1/24`. The host's INPUT chain ended with Oracle's default rule:

```
num   pkts bytes target     prot opt in     out     source               destination
5        6  1920 REJECT     0    --  *      *       0.0.0.0/0            0.0.0.0/0            reject-with icmp-host-prohibited
```

`tcpdump` on the bridge showed DHCP requests going out and no replies:

```
IP 0.0.0.0.68 > 255.255.255.255.67: BOOTP/DHCP, Request from 00:16:3e:96:83:b4, length 292
```

The sizes match: 292 bytes of DHCP, 8 of UDP header and 20 of IP header make 320, and the rule had rejected 6 packets totalling 1,920 bytes.

IPv6 worked because `iptables` only filters IPv4, and the container builds its own IPv6 address from the network the host advertises.

**Fix:** accept traffic from `lxdbr0` above the REJECT rule.

### 2. An address, but no internet

The container then had an IPv4 address, but every ping came back `Destination Host Prohibited` from the host. The FORWARD chain has the same REJECT rule, and its counter had gone from 0 to 41 packets.

**Fix:** accept forwarded traffic in and out of `lxdbr0`. Ping and `apt update` then worked. All three rules are in [`scripts/01-allow-lxd-bridge.sh`](scripts/01-allow-lxd-bridge.sh). They don't survive a reboot, which was fine for a temporary server.

### 3. Deleted a file, but the space didn't come back

`df` still showed 754 MB used after `rm`. `lsof +L1` found a process holding the deleted file open:

```
sleep   7745 ubuntu    0r   REG  252,0 789577728     0   12 /mnt/data/fill (deleted)
```

The space came back once that process ended.

### 4. "No space left on device" with 1.5 GB free

The volume had run out of inodes, not space. Every file needs one, even an empty file:

```
Filesystem              Size  Used Avail Use% Mounted on
/dev/mapper/labvg-data  1.6G  2.1M  1.5G   1% /mnt/data
Filesystem             Inodes IUsed IFree IUse% Mounted on
/dev/mapper/labvg-data  95264 95264     0  100% /mnt/data
```

![Deleted file and inode exhaustion](screenshots/lab11-deleted-file-and-inodes.png)

### 5. Checked too early

nginx reported `inactive`, and `lxc list` showed no addresses, straight after a container started. Both were fine moments later. `systemctl is-system-running --wait` waits until startup has finished.

## Takeaways

- Read the packet counters on firewall rules. They show which rule is dropping the traffic.
- Fix one fault at a time. INPUT and FORWARD were separate problems behind one symptom.
- For "no space left", check `df -h`, then `df -i`, then `lsof +L1`.
- `lvextend -r` grows the filesystem with the volume. Without `-r`, `df` shows no change.
- LXD's `dir` storage driver makes a full copy for every snapshot. ZFS, Btrfs and LVM thin pools store only the changes.
