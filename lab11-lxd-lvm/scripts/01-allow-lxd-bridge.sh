#!/usr/bin/env bash
# Run on LXD01. Lets LXD containers through Oracle's default iptables rules.
# -I puts each rule above the REJECT. The rules are lost at reboot.
set -euo pipefail

sudo iptables -I INPUT -i lxdbr0 -j ACCEPT     # DHCP and DNS from containers to the host
sudo iptables -I FORWARD -i lxdbr0 -j ACCEPT   # containers out to the internet
sudo iptables -I FORWARD -o lxdbr0 -j ACCEPT   # replies back to containers
