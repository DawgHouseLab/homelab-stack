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
