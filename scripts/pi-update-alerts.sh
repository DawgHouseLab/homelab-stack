#!/bin/sh
# Raspberry Pi: phone alerts (ntfy) after the nightly unattended-upgrades run.
# Routine news goes to your Updates feed (silent). A failed update goes to Alerts (loud).
#
# Install on the Pi:
#   1. sudo cp pi-update-alerts.sh /usr/local/bin/uu-notify && sudo chmod +x /usr/local/bin/uu-notify
#   2. Create /etc/default/uu-notify:
#        NTFY_URL=https://ntfy.yourdomain.com/your-updates-topic
#        ALERT_URL=https://ntfy.yourdomain.com/your-alerts-topic
#        PIHOLE_URL=https://pihole.yourdomain.com/admin/   (optional: opens when you tap a Pi-hole alert)
#   3. Run it after every update, even a failed one:
#        sudo mkdir -p /etc/systemd/system/apt-daily-upgrade.service.d
#        printf '[Service]\nExecStopPost=-/usr/local/bin/uu-notify\n' | sudo tee /etc/systemd/system/apt-daily-upgrade.service.d/notify.conf
#        sudo systemctl daemon-reload
#   4. Test the loud alert:  sudo env SERVICE_RESULT=test /usr/local/bin/uu-notify

. /etc/default/uu-notify 2>/dev/null || exit 0
[ -n "$NTFY_URL" ] || exit 0

push() { curl -s -m 10 ${NTFY_TOKEN:+-H "Authorization: Bearer $NTFY_TOKEN"} -H "Priority: $2" -H "Title: $3" -H "Tags: $4" ${6:+-H "Click: $6"} -d "$5" "$1" >/dev/null; }
send() { push "$NTFY_URL" low "$@"; }
alert() { push "${ALERT_URL:-$NTFY_URL}" high "$@"; }

LOG=/var/log/unattended-upgrades/unattended-upgrades.log
STATE=/var/lib/uu-notify
mkdir -p "$STATE"

# Did tonight's run fail? (systemd sets SERVICE_RESULT)
ERR=$(grep "^$(date +%F).* ERROR " "$LOG" 2>/dev/null | sed 's/.* ERROR //' | tail -1)
if [ -n "$ERR" ] || [ "${SERVICE_RESULT:-success}" != "success" ]; then
  alert "Pi update failed" "warning" "${ERR:-The nightly update stopped early.} Check: sudo tail -50 $LOG"
fi

# What got updated
UP=$(grep "^$(date +%F)" "$LOG" 2>/dev/null | sed -n 's/.*Packages that will be upgraded: //p' | tail -1)
if [ -n "$UP" ]; then
  MSG="$UP"; [ -f /var/run/reboot-required ] && MSG="$MSG. A restart is needed."
  send "Pi: $(echo "$UP" | wc -w) packages updated" "strawberry" "$MSG"
fi

# Pi-hole never updates itself, so say so once per new version
PH=$(pihole -v 2>/dev/null | grep "version is" | grep -vE "version is (v[^ ]+) \(Latest: \1\)")
if [ -n "$PH" ] && [ "$PH" != "$(cat "$STATE/pihole" 2>/dev/null)" ]; then
  send "Pi-hole update - by hand" "strawberry" "$PH. Run: pihole -up" "$PIHOLE_URL"
  echo "$PH" > "$STATE/pihole"
fi

# Packages held back for a manual upgrade, once per change
HELD=$(apt list --upgradable 2>/dev/null | grep -v "^Listing" | grep -v "^pihole" | cut -d/ -f1 | tr '\n' ' ')
if [ -n "$HELD" ] && [ "$HELD" != "$(cat "$STATE/held" 2>/dev/null)" ]; then
  send "Pi packages - update by hand" "strawberry" "Held back: $HELD. Run: sudo apt update && sudo apt full-upgrade"
  echo "$HELD" > "$STATE/held"
fi
exit 0
