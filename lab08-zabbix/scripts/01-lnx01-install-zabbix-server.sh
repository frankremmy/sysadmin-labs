#!/usr/bin/env bash
# Lab 8, Part A (LNX01): Zabbix server 8.0 LTS with MySQL and Apache on Ubuntu 24.04
# Run each block once. The schema import is not idempotent: a second run fails with
# "database exists" / "Table 'role' already exists".
set -euo pipefail
DB_PASS='<db-password>'

# Repo and packages
wget https://repo.zabbix.com/zabbix/8.0/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest+ubuntu24.04_all.deb
sudo dpkg -i zabbix-release_latest+ubuntu24.04_all.deb
sudo apt update
sudo apt install -y mysql-server zabbix-server-mysql zabbix-frontend-php zabbix-apache-conf zabbix-sql-scripts zabbix-agent2

# Database and schema (about 230 tables)
sudo mysql -e "create database zabbix character set utf8mb4 collate utf8mb4_bin; create user zabbix@localhost identified by '${DB_PASS}'; grant all privileges on zabbix.* to zabbix@localhost; set global log_bin_trust_function_creators = 1;"
zcat /usr/share/zabbix*/sql-scripts/mysql/server.sql.gz | mysql --default-character-set=utf8mb4 -uzabbix -p"${DB_PASS}" zabbix
sudo mysql -e "set global log_bin_trust_function_creators = 0;"
mysql -uzabbix -p"${DB_PASS}" zabbix -e "select count(*) from information_schema.tables where table_schema='zabbix';"

# Server config
sudo sed -i "s/^# DBPassword=/DBPassword=${DB_PASS}/" /etc/zabbix/zabbix_server.conf
# Zabbix 8.0 wants MySQL 8.4+, Ubuntu 24.04 ships 8.0. Lab-only override; in production
# run a supported MySQL (8.4 LTS) or pick Zabbix 7.0 LTS instead.
echo "AllowUnsupportedDBVersions=1" | sudo tee -a /etc/zabbix/zabbix_server.conf

sudo systemctl restart zabbix-server zabbix-agent2 apache2
sudo systemctl enable zabbix-server zabbix-agent2 apache2
systemctl is-active zabbix-server zabbix-agent2 apache2

# Let agents (active checks) and the proxy reach the server on 10051, from inside the VCN only
sudo iptables -I INPUT 1 -p tcp -s 10.10.0.0/16 --dport 10051 -j ACCEPT
sudo netfilter-persistent save
sudo apt install -y zabbix-get

# Web UI: from the Mac, not from LNX01
#   ssh -L 8080:localhost:80 lnx01   then browse to http://localhost:8080/zabbix
