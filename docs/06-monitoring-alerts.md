# 6. Monitoring and alerts

Everything ends up as a push notification on your phone through **ntfy**.

```
Grafana alert rules  ─┐
Uptime Kuma          ─┤
What's Up Docker     ─┼──▶ ntfy ──▶ phone
Seerr                ─┤
TrueNAS alerts       ─┤
smart-check.sh       ─┘
```

## ntfy

1. Deploy the `alerts` stack and add the NPM host `ntfy.yourdomain.com`.
2. Phone: install the ntfy app → **+** → your topic → *Use another server* →
   `https://ntfy.yourdomain.com` (exactly `NTFY_BASE_URL`, no trailing slash).
3. Test from any machine at home:
   `curl -d "hello" http://NAS_IP:8093/your-topic`

Senders on the NAS can use `http://NAS_IP:8093` directly.

## Grafana

The `monitoring` stack provisions the Prometheus data source and the **Home Lab** dashboard
(`stacks/monitoring/grafana/dashboards/home-lab.json`) automatically.

**Unpoller** needs a UniFi user: UniFi → Admins & Users → add a **local-only** admin with
*Network: View Only* and nothing else. Import community dashboards 11311-11315 for deep UniFi views.

**Raspberry Pi stats**: `sudo apt install prometheus-node-exporter` on the Pi.

### Alerts to your phone

Grafana's alerts come set up from [`grafana/provisioning/alerting/alerts.yml`](../stacks/monitoring/grafana/provisioning/alerting/alerts.yml):
a **Phone (ntfy)** contact point and these rules. Set `NAS_IP` and `NTFY_TOPIC` in the monitoring stack's `.env` and they work on first start.

| Alert | Fires when | For |
|---|---|---|
| Container stopped | a container that ran in the last 6 hours is gone | 3m |
| Container restarting | a container restarted more than twice in 15 minutes | 1m |
| NAS stats not reporting | Prometheus can't reach node-exporter | 5m |
| ZFS pool problem | a pool isn't ONLINE (degraded, faulted...) | 1m |
| Pool almost full | less than 900 GB free on `/mnt/tank` | 15m |
| CPU running hot | above 85 °C | 10m |
| Raspberry Pi offline | the Pi's node-exporter doesn't answer | 3m |
| UniFi stats not reporting | Unpoller can't read the gateway | 10m |
| Backup overdue | a backup hasn't succeeded in 30 hours ([docs/07](07-backups-updates.md#show-the-last-backup-on-the-dashboard)) | 10m |

Change a threshold or add a rule in that file, then restart Grafana. Rules provisioned from a file can't be edited in the Grafana UI, which keeps the file the one place they live.
If you already made alert rules in the UI, delete those first so you don't end up with two of each.

Drive health (SMART) alerts come from the daily [`scripts/smart-check.sh`](../scripts/smart-check.sh) cron job instead, so a failing drive pings you once a day, not every few minutes.

## Home energy (optional, needs a Sense monitor)

If you have a [Sense](https://sense.com) energy monitor on your breaker panel, the `energy` stack pulls its data into Prometheus.

1. Create the `energy` stack in Dockge from [`stacks/energy`](../stacks/energy). Put your Sense login in its `.env`, and set the three `PRICE_*` values to the all-in price per kWh from your power bill.
2. Prometheus already has a `sense` job in [`prometheus.yml`](../stacks/monitoring/prometheus.yml). Change the IP to your NAS.
3. Open the **Home Energy** dashboard in Grafana. It shows what you're using now, which rate period you're in, kWh by day/month/year, a per-device graph, and estimated cost broken out by time-of-use period.

Notes:
- Sense has no official API. The stack uses the community `sense_energy` library (the same one Home Assistant uses), so a Sense app change could break it. The dashboard's **Sense link** tile turns red if that happens.
- The cost panels only count from when the exporter started, and they're an estimate. Fixed monthly charges and sales tax aren't included.
- The time-of-use schedule defaults to Georgia Power's Overnight Advantage plan. Change the `TOU_*` variables for your utility.

## Drive health and HTTPS checks

Two small exporters in the monitoring stack feed the **Health** row at the top of Homepage and the **Drives & HTTPS** row in Grafana:

- **smartctl-exporter** reads each drive's SMART data: overall health, temperature, power-on time, and bad sectors (reallocated, pending or uncorrectable). It runs privileged because it reads the drives directly. Nothing to set up.
- **blackbox-exporter** loads each `https://` address you list in the `https` job in [`prometheus.yml`](../stacks/monitoring/prometheus.yml) once a minute. Change `yourdomain.com` to your domain and add a line per app. It records whether each one loaded, how long it took, and how many days the certificate has left. Since every app shares the wildcard certificate, the **Domain** card shows a stuck renewal long before anything breaks.

This overlaps with Uptime Kuma on purpose: Kuma sends the alerts, and these put the same checks on the dashboards.

The **Lab health** card's *Last backup* value needs the backup tasks to record when they finish. See [Backups](07-backups-updates.md#show-the-last-backup-on-the-dashboard).

## Logs (Loki)

Every container's output (what you'd see in Dockge's log pane) is collected by **Alloy** and stored in **Loki** for 14 days, labeled with the container and stack it came from.

- **Grafana → Explore → Loki** to search, e.g. `{container="jellyfin"} |= "error"` or `{stack="media"}`.
- The **Logs** row on the Home Lab dashboard shows error lines per container and the most recent ones across everything.
- Nothing to set up: Grafana's Loki data source is provisioned, and Alloy finds new containers on its own.

On first start Alloy reads each container's existing log history, so expect a burst for a few minutes; Loki's ingest limit is raised to allow for it. Loki and Alloy use about 250 MB of RAM together.

## UniFi security events (optional, needs a UniFi gateway)

UniFi gateways can send their security log to a SIEM: intrusion prevention (IPS) blocks, honeypot hits,
firewall blocks, admin sign-ins and more, in Common Event Format (CEF). Alloy already runs for container
logs, so it can collect these too, and the **UniFi Security** dashboard shows them:

- threats blocked, honeypot hits, logged firewall blocks and admin sign-ins, for any time range
- security events over time, by type
- the top source addresses, target ports and event types
- the raw events, newest first, with everything else UniFi sends below them

**Set it up:**
1. Deploy the `monitoring` stack. Alloy listens on **UDP 1514** (see `alloy/config.alloy`).
2. In UniFi Network: **Settings → CyberSecure → Traffic Logging → Activity Logging (Syslog)**, turn on
   **SIEM Server**, and enter `NAS_IP` and port `1514`.
3. Optional: to see firewall blocks too, turn on **Syslog** logging on the firewall policies you care about.
4. **Check:** sign in to UniFi again, then search `{job="unifi"}` in Grafana → Explore → Loki. The sign-in shows up within a few seconds.

**Alerts:** blocked attacks from the internet are constant background noise, so they stay on the
dashboard. Two rules ping your phone instead, because they point at a problem *inside* your network:
- **UniFi honeypot triggered:** something at home touched UniFi's decoy address, which usually means a device is scanning the network. Turn on the honeypot in CyberSecure first.
- **Threat blocked from a home device:** IPS blocked traffic whose source is one of your own devices.

CEF isn't standard syslog, so Alloy reads it in its "raw" mode, which it labels experimental. That's
why the `alloy` service runs with `--stability.level=experimental`. If you don't use this, you can remove
the flag, the port and the UniFi block from `alloy/config.alloy`.

## Uptime Kuma

Grafana knows whether a container is *running*; Uptime Kuma checks whether the page actually
*loads*. Add an HTTP monitor per app using its `https://` name, so the check also covers DNS,
the proxy and the certificate. Turn on **Certificate Expiry Notification** to get a warning
if the wildcard certificate ever fails to renew. Add ntfy as a notification (set as default).

Extra: a **DNS** monitor that resolves `anything.yourdomain.com` against Pi-hole and expects
the NAS IP, so you'll know if the Pi-hole rule ever disappears.

## TrueNAS

System → Alert Settings → add an ntfy/Slack-style service, or use email. Cloud Sync and
scrub failures show up there.
