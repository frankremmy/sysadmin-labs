#!/usr/bin/env bash
# Lab 8, Part G (LNX02, private subnet, no public IP): Zabbix proxy for the "Madrid office"
# Active proxy: it collects locally and pushes to the server on 10051, so the server
# never needs a way in to the remote site.
set -euo pipefail

wget https://repo.zabbix.com/zabbix/8.0/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest+ubuntu24.04_all.deb
sudo dpkg -i zabbix-release_latest+ubuntu24.04_all.deb
sudo apt update
sudo apt install -y zabbix-proxy-sqlite3 zabbix-agent2

# SQLite keeps the proxy simple: the database file is created on first start
sudo mkdir -p /var/lib/zabbix && sudo chown zabbix:zabbix /var/lib/zabbix
sudo sed -i 's/^Server=127.0.0.1/Server=10.10.10.30/; s/^Hostname=Zabbix proxy/Hostname=Madrid-proxy/; s|^DBName=.*|DBName=/var/lib/zabbix/zabbix_proxy.db|' /etc/zabbix/zabbix_proxy.conf
sudo sed -i 's/^Hostname=Zabbix server/Hostname=LNX02/' /etc/zabbix/zabbix_agent2.conf
sudo grep -E '^(Server|Hostname|DBName)=' /etc/zabbix/zabbix_proxy.conf

sudo systemctl restart zabbix-proxy zabbix-agent2
sudo systemctl enable zabbix-proxy zabbix-agent2
systemctl is-active zabbix-proxy zabbix-agent2

# Web UI: Administration > Proxies > Create proxy "Madrid-proxy", mode Active.
# Then host LNX02: Linux by Zabbix agent, interface 127.0.0.1:10050, monitored by Madrid-proxy.
