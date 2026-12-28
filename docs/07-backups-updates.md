# 7. Backups and updates

## Backups (3-2-1-ish)

| What | How | Where |
|---|---|---|
| App settings (`tank/apps`) | TrueNAS **Cloud Sync**, nightly, *snapshot mode* on | Dropbox / B2 / any rclone remote |
| Compose files (`tank/stacks`) | Separate Cloud Sync task (snapshot mode wants one dataset per task) + the `git-backup` stack | Cloud + GitHub |
| Personal files (`tank/files`) | Snapshots + Nextcloud | (add an off-site copy) |
| Media | Not backed up | Can be re-downloaded |

Tips from experience:
- **Use snapshot mode** for Cloud Sync. Without it, files that change mid-upload (databases)
  fail with "hashes differ".
- **Exclude** big, rebuildable data from the apps backup: `jellyfin/cache/**`, `monitoring/prometheus/**`.
- Keep the compose files in Git (a private repo for your real config, with `.env` files
  ignored). It's your rebuild guide if the NAS ever dies. The optional
  [`git-backup`](../stacks/git-backup) stack does this every hour on its own: create a private
  repo, start the stack, add the deploy key it prints to the repo (with write access), then set
  `BACKUP_REPO`. It records its own "last backup" time, so it shows up on the dashboard
  and in the **Backup overdue** alert with no post-script.

## TrueNAS, Pi-hole and Homebridge settings

The Cloud Sync tasks copy your app data, but not TrueNAS's own configuration, and nothing from the Pi.
The optional [`config-backup`](../stacks/config-backup) stack covers both: every night at 2:30 it saves

- the TrueNAS configuration database plus its *secret seed* (needed for a restore to keep saved passwords such as cloud credentials),
- a Pi-hole Teleporter export, and
- a full Homebridge backup,

to `apps/config-backups`, keeping 14 nights. The 3 AM apps Cloud Sync then takes them off-site.

To restore: **TrueNAS** → System → General → Manage Configuration → Upload, using the `truenas-config-….tar` (it holds both files, the same format TrueNAS's own "Save with secret seed" makes).
**Pi-hole** → Settings → Teleporter → Import. **Homebridge** → the UI's Backup & Restore page.

The secret seed decrypts the passwords stored in TrueNAS, so treat these files like a password: the folder is readable by root only.

## Show the last backup on the dashboard

Homepage's **Lab health** card shows how long ago the oldest backup last succeeded. Each backup task writes the time to a small file when it finishes, and node-exporter passes it to Prometheus.

In TrueNAS, edit each Cloud Sync task, open **Advanced Options**, and paste this into **Post-script**. Change the task name on the `echo` line (`dropbox-apps`, `dropbox-stacks`, ...) and the file name so each task has its own:

```sh
D=/mnt/tank/apps/monitoring/textfile; mkdir -p $D
echo "backup_last_success_timestamp_seconds{task=\"dropbox-apps\"} $(date +%s)" > $D/dropbox_apps.prom.tmp && mv $D/dropbox_apps.prom.tmp $D/dropbox_apps.prom
```

Use your own `APPDATA` path if it isn't `/mnt/tank/apps`. The post-script only runs when the sync succeeds, so a failing task stops updating its time, and the card turns into a growing number of hours. Any other backup job (a Git push, a script) can write a file the same way.

## Updates

Every image in this repo is **pinned to a version** (for example `grafana/grafana:13.4.0`), so anyone
copying the template gets the exact versions that were tested together.

**In the repo: Renovate.** The [Renovate](https://github.com/apps/renovate) GitHub app reads
[`renovate.json`](../renovate.json) and, once a week, opens one pull request per stack with newer
versions. CI checks each one before it's merged. Databases (MariaDB, Postgres, Redis) and Python
never get major-version PRs: upgrade those by hand after reading their release notes.
The **Dependency Dashboard** issue lists everything pending.

**On your NAS: What's Up Docker** (`tools` stack) checks daily at 9 AM. For the apps you label, it
**installs patch and minor releases on its own** (for example 13.4.0 → 13.4.1 or 13.5.0), keeps the old
image for rollback, and sends one ntfy message listing what changed. **Major releases only notify you**,
because those are the ones that change how an app works (WUD 8 → 9 changed its whole login, for example).
Update those from Dockge after reading the release notes. Keep versions pinned on your NAS too: with
`:latest`, WUD can't tell a small update from a big one.

**WUD updates the stack file along with the app.** It changes the version in that stack's `compose.yaml`,
so Dockge and the running container always agree. If WUD only replaced the container, the file would keep
the old version, and the next **Deploy** for any reason would quietly downgrade the app. To do this, WUD
can read and change everything in your stacks folder, including each stack's `.env`. It can already
control Docker, so keep its page off the internet and behind a login.

Labels control it per container:
- `wud.trigger.dockercompose.files.enabled=true`: auto-update this app. **Without it, WUD only notifies
  you**, so a new app is manual until you add the label
- `wud.tag.include` / `wud.tag.transform`: teach WUD unusual tags, like Jellyfin's `12.4ubu2604-ls64`
- `wud.tag.exclude`: skip misleading old tags (qBittorrent's 14–20 series)

Left manual on purpose:
- **WUD, NPM, Tailscale and Authelia:** you'd need them to fix anything else
- **Nextcloud and the databases:** their upgrades are worth doing by hand
- **Gluetun:** updating it from Dockge recreates qBittorrent along with it
- **The Sense exporter:** its image is only a Python base

**Don't auto-update a service that uses Compose `configs:` with inline `content:`.** Compose copies that
content in when it creates the container. WUD doesn't, so the app would come back without its settings.
This template mounts its config files from the stack folder instead, which works fine.

If an update fails or the app doesn't stay up, WUD puts the old version and file back. If it starts but
misbehaves, Uptime Kuma notices within a minute. Roll back by putting the previous version in the stack's
`compose.yaml` and clicking **Deploy**. WUD also keeps the last version of the file as `compose.yaml.back`.

**Upgrading from v1.1?** Do it in this order, so no app gets downgraded:
1. In each stack's `compose.yaml`, set every version to the one that's running (WUD's page lists them).
2. Add the new label to the apps you want updated, remove the old `wud.trigger.exclude=docker.local`
   labels, and **Deploy** each stack.
3. Add `STACKS` to the `tools` stack's `.env`, then update and deploy `tools` last.

Unused images are cleaned weekly with a TrueNAS cron job: `docker image prune -af --filter "until=168h"`.

## Off-peak schedule

Heavy disk and CPU jobs run overnight. That keeps them off the drives while people are watching
Jellyfin, and on a time-of-use power plan they land in the cheapest hours. The times below fit
Georgia Power's Overnight Advantage plan (super off-peak is 11 PM to 7 AM every day), so shift them
to match your own plan. The savings are small, since a NAS draws about the same power all day. Most
of the benefit is smoother evenings.

| Job | When | Where to set it |
|---|---|---|
| Pool scrub | Sunday 11:30 PM | TrueNAS → Data Protection → Scrub Tasks |
| SMART long test | 1st of the month, 11 PM | TrueNAS → System → Advanced → Cron Jobs |
| SMART short test | Weekly, 1 AM | TrueNAS → System → Advanced → Cron Jobs |
| Config backup | Nightly, 2:30 AM | `config-backup` stack |
| Apps Cloud Sync (off-site) | Nightly, 3 AM | TrueNAS → Data Protection → Cloud Sync |
| Pi-hole host updates | Nightly, 3:30 AM | unattended-upgrades on the Pi |
| Docker image prune | Weekly, 4 AM | TrueNAS → System → Advanced → Cron Jobs |
| Jellyfin heavy tasks (trickplay, chapter images, library scan) | Between 1 and 5 AM | Jellyfin → Dashboard → Scheduled Tasks |
| Container updates (WUD) | Daily, 9 AM | `tools` stack |

WUD stays in the morning on purpose. If an update breaks something, you're awake to see the alert
and roll it back.

The SMART long test takes 10+ hours on 6 TB drives, and it can overlap the scrub without hurting
anything; it's just slower. The [energy](../stacks/energy) stack already shades the rate periods on
its Grafana dashboard, so you can see the overnight jobs land in the cheap window.
