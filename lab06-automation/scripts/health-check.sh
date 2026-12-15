#!/usr/bin/env bash
# Disk and service health check; appends to /var/log/health-check.log
# Install: /usr/local/bin/health-check.sh (chmod 755), scheduled by /etc/cron.d/health-check
# Test the alert path: sudo THRESHOLD=1 /usr/local/bin/health-check.sh
set -uo pipefail
LOG=/var/log/health-check.log
THRESHOLD=${THRESHOLD:-80}
ts=$(date -Is)
{
  df -P -x tmpfs -x devtmpfs -x efivarfs | awk 'NR>1 {gsub("%","",$5); print $5, $6}' |
  while read -r use mnt; do
    if [ "$use" -ge "$THRESHOLD" ]; then echo "$ts WARN disk $mnt ${use}%"; else echo "$ts OK   disk $mnt ${use}%"; fi
  done
  if systemctl is-active --quiet cron; then echo "$ts OK   service cron"; else echo "$ts CRIT service cron down"; fi
  if ss -ltn | grep -q ':22 '; then echo "$ts OK   ssh listening on 22"; else echo "$ts CRIT ssh not listening"; fi
} | tee -a "$LOG"
