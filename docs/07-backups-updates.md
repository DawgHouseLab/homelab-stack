# 7. Backups and updates

## Backups (3-2-1-ish)

| What | How | Where |
|---|---|---|
| App settings (`tank/apps`) | TrueNAS **Cloud Sync**, nightly, *snapshot mode* on | Dropbox / B2 / any rclone remote |
| Compose files (`tank/stacks`) | Separate Cloud Sync task (snapshot mode wants one dataset per task) + this Git repo | Cloud + GitHub |
| Personal files (`tank/files`) | Snapshots + Nextcloud | (add an off-site copy) |
| Media | Not backed up | Can be re-downloaded |

Tips from experience:
- **Use snapshot mode** for Cloud Sync. Without it, files that change mid-upload (databases)
  fail with "hashes differ".
- **Exclude** big, rebuildable data from the apps backup: `jellyfin/cache/**`, `monitoring/prometheus/**`.
- Keep the compose files in Git (a private repo for your real config, with `.env` files
  ignored). It's your rebuild guide if the NAS ever dies.

## Updates

**What's Up Docker** (`tools` stack) checks daily at 9 AM, updates containers, keeps the old
image for rollback, and sends one ntfy message listing what changed.

Labels control it per container:
- `wud.watch.digest=true`: needed for `:latest` images
- `wud.tag.include=^16-alpine$`: databases stay on their major version
- `wud.trigger.include=ntfy.phone`: notify only. Used for Gluetun, so you update it from
  Dockge and qBittorrent gets recreated along with it

Unused images are cleaned weekly with a TrueNAS cron job: `docker image prune -af --filter "until=168h"`.
