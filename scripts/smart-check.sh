#!/bin/bash
# Daily drive health check -> ntfy alert only when something looks wrong.
# Run as root from a TrueNAS cron job (System > Advanced > Cron Jobs), e.g. daily at 8:15.
#
# Checks each disk for: overall SMART health, reallocated / pending / uncorrectable sectors,
# temperature, and whether the most recent self-test failed.

NTFY_URL="http://127.0.0.1:8093"   # your ntfy server
NTFY_TOPIC="CHANGE-ME"             # your ntfy topic
MAX_TEMP=50                        # alert above this many degrees C

msg=""
for dev in $(lsblk -dno NAME,TYPE | awk '$2=="disk"{print $1}' | grep -E '^(sd|nvme)'); do
  out=$(smartctl -a "/dev/$dev" 2>/dev/null) || true
  name="$dev ($(echo "$out" | awk -F': *' '/Device Model|Model Number/{print $2; exit}'))"

  echo "$out" | grep -qiE 'SMART overall-health self-assessment test result: PASSED|SMART Health Status: OK' \
    || msg="$msg\n$name: SMART health NOT passed"

  for attr in Reallocated_Sector_Ct Current_Pending_Sector Offline_Uncorrectable; do
    raw=$(echo "$out" | awk -v a="$attr" '$2==a{print $10}')
    [ -n "$raw" ] && [ "$raw" -gt 0 ] 2>/dev/null && msg="$msg\n$name: $attr = $raw"
  done

  temp=$(echo "$out" | awk '/Temperature_Celsius/{print $10; exit} /^Temperature:/{print $2; exit}')
  [ -n "$temp" ] && [ "$temp" -gt "$MAX_TEMP" ] 2>/dev/null && msg="$msg\n$name: running hot (${temp}C)"

  # Most recent self-test: "Completed without error" is fine; anything with "fail" is not
  last=$(echo "$out" | grep -E '^# 1 ')
  echo "$last" | grep -qi 'without error' || { echo "$last" | grep -qi 'fail' && msg="$msg\n$name: last self-test FAILED"; }
done

if [ -n "$msg" ]; then
  curl -s -H "Title: Drive health warning" -H "Priority: high" -H "Tags: warning" \
    -d "$(printf "$msg" | sed '1{/^$/d}')" "$NTFY_URL/$NTFY_TOPIC" >/dev/null
fi
