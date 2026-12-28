# 0. Quick start

One page to get from nothing to a working lab. Each step links to the detailed guide, and each
ends with a **check** so you know it worked before you build on it. Tick the boxes as you go.

## Before you start

**You'll need:**
- [ ] A NAS or Linux box with Docker. 8 GB of RAM runs everything here, at about two-thirds full; add more if you want virtual machines.
- [ ] A domain on Cloudflare (about $10 a year) and a Cloudflare API token that can edit its DNS. It's free, and nothing is exposed to the internet.
- [ ] Pi-hole on your network, used as DNS by your devices. A Raspberry Pi works well.
- [ ] A free Tailscale account, for access away from home.
- [ ] A VPN provider with WireGuard (for qBittorrent only). [Gluetun's list](https://github.com/qdm12/gluetun-wiki/tree/main/setup/providers) shows which ones work.
- [ ] The ntfy app on your phone, for alerts.

**Decide these once.** Almost every `.env` uses some of them, so write them down first:

| Value | Example | Used for |
|---|---|---|
| `TZ` | `America/New_York` | Times in logs, schedules and graphs |
| `APPDATA` | `/mnt/tank/apps` | Each app's settings folder |
| `DATA` | `/mnt/tank/media` | Downloads and the media library (one folder, so moves are instant) |
| `DOMAIN` | `example.com` | Every `https://app.example.com` name |
| `NAS_IP` | `192.168.1.10` | Give the NAS a **fixed** address in your router first |
| `PI_IP` | `192.168.1.11` | The Pi running Pi-hole (also fixed) |
| `LAN_SUBNET` | `192.168.1.0/24` | Lets your home network reach apps behind the VPN |
| `PUID` / `PGID` | `568` / `568` | The user that owns the app folders (TrueNAS's `apps` user is 568) |

## Deploy, in this order

For each stack in Dockge: **+ Compose**, give it the stack's name, paste its `compose.yaml`, paste your
filled-in `.env` from its `.env.example`, then click **Deploy** (not just Save).

1. - [ ] **TrueNAS and Dockge** ([guide](01-truenas-setup.md)): datasets, the apps user, Dockge.
   **Check:** Dockge opens and shows no stacks.
2. - [ ] **Point your domain at the NAS** ([guide](02-dns-and-https.md#point-all-the-names-at-the-nas-pi-hole)): one Pi-hole rule.
   **Check:** `nslookup anything.example.com` from your laptop prints `NAS_IP`.
3. - [ ] **`network`**: Nginx Proxy Manager and Tailscale. Get the wildcard certificate ([guide](02-dns-and-https.md#wildcard-certificate-in-nginx-proxy-manager)), then add `npm.example.com` → `NAS_IP:81` as the first proxy host.
   **Check:** `https://npm.example.com` loads with a padlock.
4. - [ ] **`alerts`**: ntfy ([guide](06-monitoring-alerts.md)). Subscribe to your topic in the phone app.
   **Check:** `curl -d "hello" http://NAS_IP:8093/your-topic` pops up on your phone.
5. - [ ] **`media`** ([guide](04-media.md)): Gluetun first, then the apps, then connect them together.
   **Check:** Gluetun shows **healthy** in Dockge, and running `wget -qO- ifconfig.me` in qBittorrent's terminal prints your VPN's address, not your home one.
6. - [ ] **`dashboard`**: Homepage. Do it after the media apps, because it needs their API keys (each app → Settings → General).
   **Check:** every card shows numbers, not "API error".
7. - [ ] **`monitoring`** ([guide](06-monitoring-alerts.md)): Prometheus, Grafana, Uptime Kuma and the rest.
   **Check:** every row at `http://NAS_IP:9090/targets` is **UP**, and the Home Lab dashboard in Grafana has data.
8. - [ ] **`tools`**: What's Up Docker.
   **Check:** it lists your containers, and you get one update summary on your phone the next day.
9. - [ ] **`cloud`** ([guide](05-nextcloud.md)): Nextcloud.
   **Check:** `https://cloud.example.com/status.php` shows `"installed":true` and the desktop app can sign in.
10. - [ ] **Remote access** ([guide](03-remote-access.md)): Tailscale split DNS and On Demand on your phone.
    **Check:** on mobile data with Wi-Fi off, `https://home.example.com` still loads.
11. - [ ] **Backups** ([guide](07-backups-updates.md)): an off-site copy of `APPDATA` and the stacks, plus the optional `config-backup` and `git-backup` stacks.
    **Check:** the next morning, **Last backup** on Homepage's Lab health card is under 24 (hours).

**Optional, any time after that:** `energy` (Sense monitor), `books` ([guide](09-books.md)), then `auth` (single sign-on, [guide](02-dns-and-https.md#single-sign-on-authelia)).
Do `auth` last, once everything else works, so a sign-in problem never hides a different one.

## Common first-run mistakes

- **"Nothing changed."** You clicked Save. **Deploy** recreates the containers.
- **A password or hash with `$` in it breaks.** In `.env`, wrap it in single quotes: `ADMIN_HASH='$argon2id$...'`.
- **"Permission denied" in an app's logs.** The `APPDATA` folder isn't owned by `PUID`/`PGID`. Fix the owner in TrueNAS → Datasets → Permissions.
- **Names don't resolve.** Devices are still using your router's DNS instead of Pi-hole. Set Pi-hole as the DNS server in your router's DHCP settings, then reconnect.
- **Gluetun stays unhealthy.** The WireGuard key, address or city is wrong. The first lines of Gluetun's log say which.
- **`toomanyrequests` when pulling images.** The registry is rate-limiting you. Wait an hour, then click **Update** again; nothing restarts until every pull succeeds.
- **Homepage: "Host validation failed."** Add the address you're opening it from to `HOMEPAGE_ALLOWED_HOSTS`.
- **Locked out after adding Authelia.** NPM's own admin page is always at `http://NAS_IP:81`. Remove the block from the host's Advanced tab there.

More real problems and fixes: [Lessons learned](08-troubleshooting.md).
