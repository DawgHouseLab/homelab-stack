# Changelog

Notable changes to this template. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.3.0] - 2026-12-31

### Added
- **Matching themes:** one color file restyles Radarr, Sonarr, Prowlarr, qBittorrent, Seerr and Dockge through
  NPM, plus Jellyfin and Nextcloud tips, in [docs/09](docs/09-theming.md). (#41, #43)
- **A "be right back" page** when an app is down or restarting, which opens the app once it's back, in
  [docs/09](docs/09-theming.md#a-be-right-back-page). (#43)
- **A page for mistyped addresses** that guesses which app you meant, in
  [docs/09](docs/09-theming.md#a-page-for-mistyped-addresses). (#44)
- **Your own intro before movies:** how to play a short clip before each movie with Jellyfin's Local Intros
  plugin, in [docs/04](docs/04-media.md#your-own-intro-before-movies-optional). (#40)
- **Your own logo on the sign-in page:** drop a `logo.png` in Authelia's `assets` folder, in
  [docs/02](docs/02-dns-and-https.md#your-own-logo-on-the-sign-in-page-optional). (#40)

### Changed
- **Lower memory use:** Jellyfin, the \*arr apps, Grafana, Prometheus, Loki and Alloy hand memory back sooner, in
  [docs/08](docs/08-troubleshooting.md#the-nas-is-low-on-memory). (#44)
- Grafana no longer loads its CloudWatch, Google Cloud and Jaeger plugins. If you use one, remove it from
  `GF_PLUGINS_DISABLE_PLUGINS` in the `monitoring` stack. (#44)
- New Homepage screenshots, including the phone view. (#43)
- Raspberry Pi update alerts use clearer emoji. (#42)

### Upgrading
Nothing here breaks an existing setup. For the memory settings, copy the new lines into your `media` and
`monitoring` stacks and deploy. The themes and pages are optional and need the new `snippets/theme` folder.

## [1.2.0] - 2026-12-28

### Added
- **Three notification feeds:** Alerts (loud), Media (normal) and Updates (silent), with plainer wording,
  and links that open the right app when you tap an alert. Set up in
  [docs/06](docs/06-monitoring-alerts.md#three-feeds). (#39)
- **Raspberry Pi update alerts:** `scripts/pi-update-alerts.sh` reports what the Pi updated overnight, and
  sends a loud alert if an update fails. (#39)
- **WUD failure alerts:** a loud message when an app update fails or gets rolled back. (#39)
- **Off-peak schedule** for scrubs, drive tests and other heavy jobs, in
  [docs/07](docs/07-backups-updates.md#off-peak-schedule).
- **Quick-start checklist** in [docs/00](docs/00-quick-start.md). (#29)

### Changed
- **WUD updates your stack files too:** auto-updates now change the version in each stack's `compose.yaml`
  along with the container, so a later Deploy no longer downgrades apps. Auto-update is now opt-in per app
  with a label, and `tools` needs a new `STACKS` setting. Upgrade steps are in
  [docs/07](docs/07-backups-updates.md). (#38)
- WUD installs only patch and minor releases by itself, and uses version 9's admin login. (#30, #31)
- **`tools` needs two more settings:** `DOMAIN`, and `NTFY_TOPIC_UPDATES` if you want the silent feed. (#39)
- App versions updated to the ones I'm running now. (#39)

### Security
- **Grafana needs a sign-in by default.** View-only access without one also let anyone on the network read
  the alert settings, including the ntfy topic. Turn it back on for a wall screen if you're fine with that. (#39)
- Authelia accepts only its session cookie. (#28)

## [1.1.0] - 2026-12-17

### Added
- **Single sign-on (optional `auth` stack):** Authelia puts one sign-in page with a password and a passkey
  in front of the admin apps, through NPM. Includes NPM snippets, a paste-in block for each app and setup
  docs, plus how to skip each app's own login afterwards. (#18, #23, #25)
- **Centralized logs:** Loki and Alloy in the monitoring stack collect every container's logs, keep them
  for 2 weeks, and add a Logs row to the Grafana dashboard. (#17, #21)
- **Config backups (optional `config-backup` stack):** nightly copies of the TrueNAS configuration, the
  Pi-hole teleporter export and a Homebridge backup, with the last 14 kept. (#15, #16, #20)
- **Git backup (optional `git-backup` stack):** pushes the stacks folder to a private repo each night and
  refuses to push anything that looks like a secret. (#8, #14)
- **Grafana alerts as code:** alert rules and the ntfy contact point are provisioned from files, including
  a "backup overdue" alert. (#6, #14)
- **Health on Homepage and Grafana:** a Lab health card (sites, exporters, backups), drive health from
  smartctl-exporter, HTTPS checks and certificate expiry from blackbox-exporter, and today's energy cost. (#13)
- **Renovate:** every image is pinned to a version, and Renovate opens one weekly PR per stack, checked by CI. (#19, #22)
- `CHANGELOG.md`. (#10)

### Changed
- All images pinned to specific versions instead of `latest`; databases stay on their major version. (#22)
- The git-backup secret check ignores `${VAR}` references and file paths. (#23)

## [1.0.0] - 2026-12-15

First public release: Dockge stacks for media (Jellyfin and the *arr apps), the Homepage dashboard,
Nginx Proxy Manager with wildcard HTTPS, Tailscale, Nextcloud, monitoring (Prometheus, Grafana, Uptime Kuma,
UniFi Poller), ntfy alerts and the Sense energy exporter, with docs for each step.

[1.3.0]: https://github.com/DawgHouseLab/homelab-stack/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/DawgHouseLab/homelab-stack/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/DawgHouseLab/homelab-stack/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/DawgHouseLab/homelab-stack/releases/tag/v1.0.0
