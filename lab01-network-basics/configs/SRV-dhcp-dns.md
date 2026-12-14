# SRV: DHCP and DNS settings (Packet Tracer server)

## Static IP

| Setting | Value |
|---|---|
| IP address | 192.168.0.130 |
| Mask | 255.255.255.128 |
| Gateway | 192.168.0.129 |
| DNS | 192.168.0.130 |

## DHCP pools

| Pool | Gateway | DNS | Start IP | Mask | Max users |
|---|---|---|---|---|---|
| serverPool (IT, VLAN 20) | 192.168.0.129 | 192.168.0.130 | 192.168.0.140 | 255.255.255.128 | 50 |
| STAFF (VLAN 10) | 192.168.0.1 | 192.168.0.130 | 192.168.0.10 | 255.255.255.128 | 50 |

Packet Tracer won't let you delete `serverPool`, so it has to be edited into the IT pool rather than adding a second pool for the same subnet.

## DNS

| Name | Type | Address |
|---|---|---|
| srv.lab.local | A | 192.168.0.130 |
