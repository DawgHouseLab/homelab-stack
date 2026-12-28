# 1. TrueNAS + Docker basics

## Pool and folders (datasets)

One pool (`tank`, a 2-drive mirror here) with these datasets:

| Dataset | Used for |
|---|---|
| `tank/apps` | Each app's settings (`/mnt/tank/apps/<app>`) |
| `tank/stacks` | Dockge's compose files (`/mnt/tank/stacks/<stack>`) |
| `tank/data` | Media and downloads: `data/media/{movies,tv}` and `data/torrents/{movies,tv}`, plus `data/books/{ingest,library}`, `data/audiobooks` and `data/podcasts` for the optional books stack |
| `tank/files` | Personal files, shown in Nextcloud |

Keep `media` and `torrents` **inside the same dataset** (`data`). That lets Radarr/Sonarr
*hardlink* finished downloads instead of copying them: instant, and no double disk usage.

Give the built-in `apps` user (uid/gid **568**) ownership of `apps` and `data`, and use
`PUID=568 / PGID=568` in the compose files. (Seerr's folder is the exception: owner `1000:1000`.)

## Snapshots

Data Protection → Periodic Snapshot Tasks. Snapshots are instant, free until data changes,
and they save you from "I deleted the wrong thing" or a bad app update:
- `tank/apps`, `tank/stacks`: daily, keep 2 weeks
- `tank/files`: hourly, keep 2 weeks + daily, keep 30 days
- `tank/data`: optional (media can be re-downloaded)

## Dockge

Install Dockge from the TrueNAS Apps catalog and point its stacks folder at `/mnt/tank/stacks`.

Two Dockge habits worth learning early:
- **Save** only writes the file. **Deploy** saves *and* recreates the containers. If a change
  "didn't work", you probably clicked Save.
- Each stack has its own `.env` box. Put secrets there, never in `compose.yaml`.

## Intel graphics (Jellyfin hardware transcoding)

Pass `/dev/dri` into Jellyfin (already in `stacks/media/compose.yaml`) and enable
Intel QSV in Jellyfin → Dashboard → Playback. If the kernel log complains about missing
GuC firmware, adding the boot option `i915.enable_guc=0` (System → Advanced → Kernel)
fixed it on this box.

## Drive care

- SMART short test weekly and long test monthly (System → Advanced → Cron Jobs, using `smartctl -t short|long`). See the [off-peak schedule](07-backups-updates.md#off-peak-schedule) for times.
- Run [`scripts/smart-check.sh`](../scripts/smart-check.sh) daily from cron so you get a phone alert only when a drive looks wrong.
- A pool scrub runs automatically (Data Protection → Scrub Tasks); leave it on.
