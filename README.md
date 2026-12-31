<div align="center">

# Home Lab Stack

**A complete, self-hosted home server you can copy:** media streaming and automation, a personal cloud,
real HTTPS for every app, private remote access, and monitoring that pings your phone when something breaks.

[![Validate](https://github.com/DawgHouseLab/homelab-stack/actions/workflows/validate.yml/badge.svg)](https://github.com/DawgHouseLab/homelab-stack/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Last commit](https://img.shields.io/github/last-commit/DawgHouseLab/homelab-stack)](https://github.com/DawgHouseLab/homelab-stack/commits/main)
![Docker Compose](https://img.shields.io/badge/Docker_Compose-2496ED?logo=docker&logoColor=white)
![TrueNAS](https://img.shields.io/badge/TrueNAS_SCALE-0095D5?logo=truenas&logoColor=white)
![Tailscale](https://img.shields.io/badge/Tailscale-242424?logo=tailscale&logoColor=white)

<img src="docs/images/homepage.jpg" alt="Homepage dashboard, Overview tab: lab health, servers, network, power and media" width="900">

<details><summary>See every app, the phone view and a full-size graph</summary><br>
<img src="docs/images/homepage-apps.jpg" alt="Homepage dashboard, Apps tab: every app with live stats, plus the behind-the-scenes services" width="900">
<br><br>
<img src="docs/images/homepage-phone.jpg" alt="Homepage on a phone: overview with favorite apps, a 7-day forecast, and drive health" width="900">
<br><br>
<img src="docs/images/homepage-graph.jpg" alt="A week of NAS CPU and memory, with markers where apps were updated or restarted" width="900">
<br><br>
<sub>This is my own Homepage with custom styling on top. The template gives you the same apps and stats in Homepage's standard look.</sub>
</details>

</div>

## Why this exists

I built this lab on a **UGREEN DXP4800 Pro running TrueNAS SCALE** plus a **Raspberry Pi** (Pi-hole + Homebridge),
and wrote everything down so friends could build their own. Every stack is plain Docker Compose,
managed in [Dockge](https://github.com/louislam/dockge), and every file is commented so you can see what each piece does and why.
It also works on any Linux box with Docker.

> Fork it, fill in each stack's `.env`, and you have the same setup.

The network around it (UniFi gateway and Wi-Fi, VLANs and firewall zones, Pi-hole and Homebridge on the Pi) lives in its companion repo, [**home-network**](https://github.com/DawgHouseLab/home-network). For the whole picture, see the [case study](https://dawghouselab.github.io/home-network/).

## What's inside

| Stack | Apps | What it does |
|---|---|---|
| [`network`](stacks/network) | Tailscale, Nginx Proxy Manager | Remote access with nothing exposed to the internet; `https://app.yourdomain.com` names with a free wildcard certificate |
| [`media`](stacks/media) | Jellyfin, Seerr, Radarr, Sonarr, Prowlarr, qBittorrent + Gluetun, Jellystat, Recyclarr | Request → find → download (VPN only) → organize → stream, with viewing stats |
| [`cloud`](stacks/cloud) | Nextcloud, MariaDB, Redis | A self-hosted Dropbox with phone and desktop sync |
| [`dashboard`](stacks/dashboard) | Homepage | One page with every app, live stats, and status dots |
| [`monitoring`](stacks/monitoring) | Prometheus, Grafana, node-exporter, cAdvisor, Pi-hole exporter, Unpoller, Uptime Kuma, smartctl-exporter, blackbox-exporter, Loki, Alloy | Graphs for the NAS, containers, DNS, UniFi network and drive health; searchable logs from every container; HTTPS and certificate checks; alerts when something breaks |
| [`alerts`](stacks/alerts) | ntfy | Your own push notifications; every alert in the lab ends up on your phone |
| [`tools`](stacks/tools) | What's Up Docker | Daily update check, auto-updates, one summary notification |
| [`energy`](stacks/energy) *(optional)* | Sense exporter | Whole-home power from a Sense monitor, with time-of-use cost tracking in Grafana |
| [`git-backup`](stacks/git-backup) *(optional)* | Git | Hourly commit of every compose file and the Homepage config to a private repo, with a check that stops passwords from being committed |
| [`config-backup`](stacks/config-backup) *(optional)* | Alpine | Nightly copies of the TrueNAS configuration, Pi-hole and Homebridge, kept 14 days and picked up by the off-site backup |
| [`auth`](stacks/auth) *(optional)* | Authelia | One sign-in page with a password and a passkey (Face ID / Touch ID) in front of the admin apps |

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
- **You hear about problems, not noise.** Grafana alerts on real problems (container down, pool filling up, Pi offline, drives), Uptime Kuma catches "running but broken" and certificate expiry, and WUD sends one silent update summary a day.

## Screenshots

| Grafana: NAS, containers, DNS and network | Uptime Kuma: every app checked every minute |
|---|---|
| <img src="docs/images/grafana.jpg" alt="Grafana Home Lab dashboard"> | <img src="docs/images/uptime-kuma.jpg" alt="Uptime Kuma monitors"> |

## Getting started

**New here? Start with the [quick-start checklist](docs/00-quick-start.md):** what you need, the order to deploy the stacks in, and a check after each one.

1. **[TrueNAS + Docker basics](docs/01-truenas-setup.md)**: datasets, the apps user, Dockge
2. **[DNS, domain and HTTPS](docs/02-dns-and-https.md)**: Pi-hole, a Cloudflare domain, the wildcard certificate
3. **[Remote access](docs/03-remote-access.md)**: Tailscale, split DNS, phone On Demand
4. **[Media stack](docs/04-media.md)**: folder layout, VPN, connecting the apps together
5. **[Nextcloud](docs/05-nextcloud.md)**: proxy settings, trusted domains, existing folders
6. **[Monitoring and alerts](docs/06-monitoring-alerts.md)**: Grafana, Uptime Kuma, ntfy, drive checks
7. **[Backups and updates](docs/07-backups-updates.md)**
8. **[Lessons learned / troubleshooting](docs/08-troubleshooting.md)**: the problems I actually hit
9. **[Matching themes](docs/09-theming.md)** (optional): one look across Jellyfin, Seerr, the *arr apps and more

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
| 9550 | Sense exporter (optional) | 9091 | Authelia (optional) |

## Roadmap

**v1.2** is out: separate feeds for alerts, media and updates, and container updates that keep your stack files in sync (see the [changelog](CHANGELOG.md)). Next up: a backup Pi-hole with automatic sync, a Grafana wall screen and more. Follow along on the [open issues](https://github.com/DawgHouseLab/homelab-stack/issues). Ideas and suggestions are welcome.

## Disclaimer

This is a personal project shared as-is. Use the media tools only for content you have the
rights to, and check what your VPN provider and local laws allow.

## License

[MIT](LICENSE). Use it, change it, share it.
