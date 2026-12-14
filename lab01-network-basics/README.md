# Lab 1: Network basics in Packet Tracer

**Goal:** build two VLANs, route between them, hand out addresses by DHCP from a server in one VLAN to both, and resolve names with DNS. Then break things and fix them with the same layer-by-layer checks I use on real faults.

**Tools:** Cisco Packet Tracer 9.0 &nbsp;·&nbsp; **Time:** about 2 hours

## Topology

![Topology: R1, SW1, four PCs and a server](screenshots/lab01-step1-topology-cabled.png)

| | VLAN 10 (Staff) | VLAN 20 (IT) |
|---|---|---|
| Network | 192.168.0.0/25 | 192.168.0.128/25 |
| Gateway (R1) | 192.168.0.1 | 192.168.0.129 |
| Usable range | .2 to .126 | .130 to .254 |
| Devices | PC1, PC2 | PC3, PC4, SRV (192.168.0.130, static) |

Router: Cisco 2911. Switch: Cisco 2960-24TT. All links copper straight-through. Full configs are in [`configs/`](configs/), and the Packet Tracer file is [`lab1-vlans.pkt`](lab1-vlans.pkt) if you want to open the network yourself.

**Why a /25 gives 126 usable addresses, not 128:** a /25 leaves 7 host bits, so 2⁷ = 128 addresses. The first is the network address and the last is the broadcast address, so 128 − 2 = 126.

## 1. VLANs on the switch

Fa0/1–2 go into VLAN 10, Fa0/3–5 into VLAN 20, and Gig0/1 (up to the router) becomes a trunk that carries both VLANs with 802.1Q tags.

![Switch VLAN config](screenshots/lab01-step2-switch-vlan-config.png)
![show vlan brief](screenshots/lab01-step2-show-vlan-brief.png)

Gig0/1 still showed under VLAN 1 at this point, because the router's end of the cable was still shut down, so the trunk wasn't up yet.

## 2. Router-on-a-stick

One physical router port, two sub-interfaces, each one the gateway for its VLAN.

![Router sub-interfaces](screenshots/lab01-step3-router-subinterfaces-config.png)
![show ip interface brief](screenshots/lab01-step3-show-ip-interface-brief.png)
![show interfaces trunk](screenshots/lab01-step3-show-interfaces-trunk.png)

## 3. DHCP and DNS on the server

The server holds a pool for each VLAN and an A record for `srv.lab.local`.

![DHCP pools](screenshots/lab01-step4-dhcp-it-pool-wrong-start-ip.png)
![STAFF pool](screenshots/lab01-step4-dhcp-staff-pool.png)
![DNS A record](screenshots/lab01-step4-dns-a-record.png)

## What broke, and how I found it

### 1. "DHCP request successful", with the wrong settings

PC3 and PC4 got addresses, but with gateway and DNS set to `192.168.0.10`, which isn't even in the IT subnet. They could talk inside their VLAN but not leave it.

![PC3 lease with the wrong gateway](screenshots/lab01-step4-pc3-dhcp-success-but-wrong-gateway.png)

**Cause:** I had added a new "IT" pool instead of editing the default `serverPool`. Two pools covered the same subnet and the leftover default won. My new pool also started at `.128`, which is the subnet's network address.
**Fix:** removed the extra pool and edited `serverPool` to start at `.140` with gateway `.129` and DNS `.130`, then renewed the leases.

![PC3 lease after the fix](screenshots/lab01-step4-pc3-dhcp-fixed-correct-gateway.png)
![PC3 pings the server by name](screenshots/lab01-step4-pc3-ping-srv-by-name.png)

**Lesson:** a successful lease isn't a correct one. Check the gateway and DNS the client actually received.

### 2. The server lost its own IP

While switching devices between Static and DHCP, I toggled the server too, and Packet Tracer wiped its static settings. A DHCP server with no address serves nobody.

**Fix:** put the static IP back. Servers stay static.

### 3. The Staff VLAN couldn't get an address at all

PC1 and PC2 failed even though a STAFF pool was waiting on the server.

![PC1 DHCP failed](screenshots/lab01-step4-pc1-dhcp-failed.png)

**Cause:** a client with no IP finds a DHCP server by broadcasting, and routers don't forward broadcasts. PC1's request never left VLAN 10, and the server is in VLAN 20.
**Fix:** a DHCP relay on the VLAN 10 gateway. The router catches the broadcast and forwards it to the server, stamped with its own `.1` address so the server knows to answer from the STAFF pool.

```
interface g0/0.10
 ip helper-address 192.168.0.130
```

![Relay configured](screenshots/lab01-step5-router-dhcp-relay-helper-address.png)
![PC1 gets an address through the relay](screenshots/lab01-step5-pc1-dhcp-via-relay.png)
![PC2 gets an address through the relay](screenshots/lab01-step5-pc2-dhcp-via-relay.png)

### 4. Ping to 192.168.0.140 timed out

From PC1, the server answered by name but `192.168.0.140` timed out.

**How I narrowed it down:** the server is also in VLAN 20, so reaching it proved the router, trunk and routing were fine. The problem had to be the target host. `ipconfig` on PC3 showed it now held `.141`: the addresses had been handed out in a different order after the fixes.

![PC3's actual address](screenshots/lab01-step6-pc3-ipconfig-actual-address.png)
![PC1 pings PC3 across VLANs](screenshots/lab01-step6-pc1-ping-pc3-across-vlans.png)

**Lesson:** check the address a device actually has before assuming the network is broken.

## Result

Staff reaches IT through the router, by IP and by name. The ping replies show **TTL=127**: Windows starts at 128 and each router takes one off, so the traffic crossed exactly one router, R1.

## Takeaways

- Troubleshoot in layers: address → gateway → DNS → route → target host.
- Routers don't forward broadcasts; DHCP across VLANs needs a relay (`ip helper-address`).
- "Successful" isn't the same as "correct". Check what the client actually received.
- Servers get static addresses, and you don't toggle them.
