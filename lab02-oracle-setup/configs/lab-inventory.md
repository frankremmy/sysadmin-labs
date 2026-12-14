# Lab inventory

Region: Italy North (Turin), eu-turin-1
VCN: lab-vcn, 10.10.0.0/16
Public subnet: 10.10.10.0/24 (Malta site)
Private subnet: 10.10.20.0/24 (Madrid site, used in Lab 14)

| Host  | Role                         | OS                  | Shape            | Private IP  | Public IP | Login   |
|-------|------------------------------|---------------------|------------------|-------------|-----------|---------|
| DC01  | Domain controller, DNS, DHCP | Windows Server 2022 | E5.Flex 1/16     | 10.10.10.10 | (redacted) | opc     |
| SRV01 | Member server: CA, NPS, Veeam | Windows Server 2022 | E5.Flex 1/16     | 10.10.10.20 | (redacted) | opc     |
| LNX01 | Zabbix server, storage       | Ubuntu 24.04 x86    | E5.Flex 1/12 (temporary; A1 out of capacity in Turin) | 10.10.10.30 | (redacted) | ubuntu  |

Passwords live in a password manager, never in this file.

## Security list (public subnet)

| Direction | Source            | Protocol / port | Why                     |
|-----------|-------------------|-----------------|-------------------------|
| Ingress   | MY.IP/32          | TCP 22          | SSH from my Mac only    |
| Ingress   | MY.IP/32          | TCP 3389        | RDP from my Mac only    |
| Ingress   | 10.10.0.0/16      | All             | Servers talk privately  |

## Change log

| Date       | Change | Checked by |
|------------|--------|------------|
| 2026-12-14 | VCN rebuilt as 10.10.0.0/16 (wizard kept default 10.0.0.0/16 first time) | Frank |
| 2026-12-14 | LNX01 created on E5.Flex; A1 out of capacity in eu-turin-1 | Frank |
| 2026-12-14 | SSH from Mac blocked locally by NordVPN filter; workaround: ProxyCommand via nc | Frank |
