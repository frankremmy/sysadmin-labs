#!/usr/bin/env bash
# Lab 8, Part D (LNX01): a "Log file" media type, a stand-in for email or Teams
# In the web UI: Alerts > Media types > Script, script name log-alert.sh,
# parameters {ALERT.SENDTO} {ALERT.SUBJECT} {ALERT.MESSAGE}, plus Problem and
# Problem recovery message templates. Then give Admin that media and enable the
# "Report problems to Zabbix administrators" action.
set -euo pipefail

sudo tee /usr/lib/zabbix/alertscripts/log-alert.sh > /dev/null <<'EOF'
#!/bin/bash
echo "$(date -Is) | to=$1 | $2 | $3" >> /var/log/zabbix/alerts.log
EOF
sudo chmod +x /usr/lib/zabbix/alertscripts/log-alert.sh
sudo touch /var/log/zabbix/alerts.log
sudo chown zabbix:zabbix /var/log/zabbix/alerts.log

# Part E test: on DC01 run Stop-Service DNS, wait ~3 minutes, then:
#   sudo tail /var/log/zabbix/alerts.log
# Start-Service DNS, wait a minute or two, and tail again for the recovery line.
