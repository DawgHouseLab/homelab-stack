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

### Alert rules worth having

Alerting → Contact points → **Webhook** to `http://NAS_IP:8093/your-topic?template=grafana`
(ntfy formats Grafana alerts nicely). Then rules like:

| Alert | Query (PromQL) | For |
|---|---|---|
| Container stopped | `time() - container_last_seen{name!=""} > 120` | 5m |
| Pool filling up | `node_filesystem_avail_bytes{job="nas",mountpoint="/mnt/tank"} / node_filesystem_size_bytes{job="nas",mountpoint="/mnt/tank"} < 0.15` | 30m |
| NAS running hot | `max(node_hwmon_temp_celsius{job="nas"}) > 80` | 10m |
| Pi offline | `up{job="pi"} < 1` | 3m |
| UniFi stats missing | `up{job="unifi"} < 1` (No data → Alerting) | 10m |
| High memory | RAM query from the dashboard `> 90` | 15m |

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
