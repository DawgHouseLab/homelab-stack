# Home Lab Stack

A complete, self-hosted home server: media streaming and automation, a personal cloud,
real HTTPS for every app, private remote access, monitoring with phone alerts, and
automatic updates. All of it runs as Docker Compose stacks managed in [Dockge](https://github.com/louislam/dockge).

It's built and running on a **UGREEN DXP4800 Pro with TrueNAS SCALE** and a **Raspberry Pi**
(Pi-hole + Homebridge), but works on any Linux box with Docker. Every file is commented,
so you can follow what each part does and why.

> Fork it, change the IPs and domain in each `.env`, and you have the same setup.

## What's inside

| Stack | Apps | What it does |
|---|---|---|
| [`network`](stacks/network) | Tailscale, Nginx Proxy Manager | Remote access with nothing exposed to the internet; `https://app.yourdomain.com` names with a free wildcard certificate |
| [`media`](stacks/media) | Jellyfin, Seerr, Radarr, Sonarr, Prowlarr, qBittorrent + Gluetun, Jellystat, Recyclarr | Request → find → download (VPN only) → organize → stream, with viewing stats |
| [`cloud`](stacks/cloud) | Nextcloud, MariaDB, Redis | A self-hosted Dropbox with phone and desktop sync |
| [`dashboard`](stacks/dashboard) | Homepage | One page with every app, live stats, and status dots |
| [`monitoring`](stacks/monitoring) | Prometheus, Grafana, node-exporter, cAdvisor, Pi-hole exporter, Unpoller, Uptime Kuma | Graphs for the NAS, containers, DNS and UniFi network; alerts when something breaks |
| [`alerts`](stacks/alerts) | ntfy | Your own push notifications; every alert in the lab ends up on your phone |
| [`tools`](stacks/tools) | What's Up Docker | Daily update check, auto-updates, one summary notification |

Plus [`scripts/smart-check.sh`](scripts/smart-check.sh), a daily drive-health check that only pings you when a disk looks wrong.

## How it fits together

```mermaid
flowchart LR
  subgraph Phone/Laptop
    U[You]
  end
  U -- "home Wi-Fi" --> PH[Pi-hole DNS<br/>*.yourdomain.com → NAS]
  U -- "away: Tailscale<br/>(auto, On Demand)" --> TS[Tailscale]
  TS --> PH
  PH --> NPM[Nginx Proxy Manager<br/>wildcard HTTPS cert]
  NPM --> APPS[Jellyfin · Seerr · Nextcloud · Grafana · ...]
  CF[Cloudflare DNS API] -. "DNS challenge<br/>(no open ports)" .-> NPM
  APPS --> PROM[Prometheus] --> GRAF[Grafana alerts]
  KUMA[Uptime Kuma] --> NTFY
  GRAF --> NTFY[ntfy] --> U
  WUD[What's Up Docker] --> NTFY
```

Key ideas:
- **Nothing is open to the internet.** No port forwarding. HTTPS certificates come from Let's Encrypt using a *DNS challenge* through the Cloudflare API, and the domain has no public records at all.
- **The same names work everywhere.** At home, Pi-hole answers `*.yourdomain.com` with the NAS's address. Away, Tailscale sends your DNS to Pi-hole over the tunnel. Your phone only turns Tailscale on when it leaves home Wi-Fi.
- **Only the torrent client uses the VPN.** qBittorrent lives inside Gluetun's network, so it physically can't reach the internet if the VPN drops.
- **You hear about problems, not noise.** Grafana alerts on real problems (container down, pool filling up, Pi offline, drives), Uptime Kuma catches "running but broken" and certificate expiry, and WUD sends one update summary a day.

## Getting started

1. **[TrueNAS + Docker basics](docs/01-truenas-setup.md)**: datasets, the apps user, Dockge
2. **[DNS, domain and HTTPS](docs/02-dns-and-https.md)**: Pi-hole, a Cloudflare domain, the wildcard certificate
3. **[Remote access](docs/03-remote-access.md)**: Tailscale, split DNS, phone On Demand
4. **[Media stack](docs/04-media.md)**: folder layout, VPN, connecting the apps together
5. **[Nextcloud](docs/05-nextcloud.md)**: proxy settings, trusted domains, existing folders
6. **[Monitoring and alerts](docs/06-monitoring-alerts.md)**: Grafana, Uptime Kuma, ntfy, drive checks
7. **[Backups and updates](docs/07-backups-updates.md)**
8. **[Lessons learned / troubleshooting](docs/08-troubleshooting.md)**: the problems I actually hit

Each stack folder has a `compose.yaml` and a `.env.example`. In Dockge: create the stack,
paste the compose file, paste your filled-in `.env`, then click **Deploy**.

## Ports

| Port | App | Port | App |
|---|---|---|---|
| 80/443/81 | Nginx Proxy Manager | 5055 | Seerr |
| 3000 | Grafana | 7878 | Radarr |
| 3001 | Jellystat | 8080 | qBittorrent (via Gluetun) |
| 3002 | What's Up Docker | 8086 | Nextcloud |
| 3003 | Homepage | 8093 | ntfy |
| 3004 | Uptime Kuma | 8096 | Jellyfin |
| 9090 | Prometheus | 8989 | Sonarr |
| 9100 | node-exporter (host) | 9696 | Prowlarr |

## Disclaimer

This is a personal project shared as-is. Use the media tools only for content you have the
rights to, and check what your VPN provider and local laws allow.

## License

[MIT](LICENSE). Use it, change it, share it.
