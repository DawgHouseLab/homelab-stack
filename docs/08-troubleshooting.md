# 8. Lessons learned / troubleshooting

Real problems from building this, and what fixed them.

**"I changed the compose file but nothing happened."**
Dockge's *Save* only writes the file. Click **Deploy**.

**Homepage: "Host validation failed".**
Add the exact address you're opening it from to `HOMEPAGE_ALLOWED_HOSTS` and redeploy.

**Nextcloud login fails on a new address (phone app), but the browser seems fine.**
An old `return 301 ...` in the NPM host's *Advanced* tab was silently redirecting every
request to a different address. The browser followed it; the app's login flow didn't.
Check `https://cloud.yourdomain.com/status.php` loads *without* changing address.

**ntfy messages appear in the iPhone app but never pop up.**
iOS push is relayed through ntfy.sh and matched on `NTFY_BASE_URL`. The phone's subscription
must use exactly that address. Re-subscribe after changing it.

**Nextcloud doesn't show files copied into its folder from outside.**
Turn on `filesystem_check_changes` for the external mount and run `occ files:scan` on a schedule.

**Cloud Sync backup fails with "corrupted on transfer: hashes differ".**
Files changed during upload. Turn on snapshot mode (one dataset per task).

**Cloudflare certificate request fails: "Error parsing credentials... line 2".**
The `=` in `dns_cloudflare_api_token=...` got deleted. The "DSA is deprecated" lines are harmless warnings.

**A Wi-Fi camera/doorbell keeps dropping its stream.**
Check its signal in UniFi (Unpoller makes this easy in Grafana). Below about −70 dBm video is
unreliable. Moving it to 2.4 GHz can help, but in apartments/townhomes 2.4 GHz is often too
congested (check channel utilization first). The real fix is an access point closer to it.

**Raspberry Pi SD card filling up.**
Usual suspects: `apt clean`, journal logs (`journalctl --vacuum-size=100M` and set
`SystemMaxUse=100M`), and Pi-hole's query database. Lower retention with
`sudo pihole-FTL --config database.maxDBdays 30`, then compact it (DNS is down ~1 min):
`sudo systemctl stop pihole-FTL; sudo pihole-FTL sqlite3 /etc/pihole/pihole-FTL.db "VACUUM;"; sudo systemctl start pihole-FTL`

**Grafana panels show odd numbers after adding a second machine.**
Queries without a `job=` filter mix every machine's metrics. Add `{job="nas"}` / `{job="pi"}`.

**TrueNAS 25+/27: SMART API calls are gone.**
Use `smartctl` directly (see `scripts/smart-check.sh`).

## The NAS is low on memory

The `media` and `monitoring` stacks already ask their biggest apps to hand memory back sooner:
`DOTNET_GCConserveMemory=7` for Jellyfin and the *arr apps, `GOGC=50` for Grafana, Prometheus, Loki and Alloy. On my
NAS those nine apps went from about 1.6 GB to 1.2 GB right after the change, part of it from the restart. If an app
ever feels slow, delete its line and deploy again.

Grafana also skips three cloud plugins (`GF_PLUGINS_DISABLE_PLUGINS`). Remove any you use.
