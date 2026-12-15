# 5. Nextcloud

The linuxserver image includes an `occ` command. Run it from the container's console
(Dockge → cloud stack → nextcloud → bash), e.g. `occ status`.

## After the setup wizard

```bash
# Add your HTTPS name (pick the next free number)
occ config:system:get trusted_domains
occ config:system:set trusted_domains 2 --value=cloud.yourdomain.com

# It sits behind Nginx Proxy Manager
occ config:system:set overwriteprotocol --value=https
occ config:system:set trusted_proxies 0 --value=172.16.0.0/12

# Background jobs via cron are more reliable than "AJAX"
occ background:cron
```

## NPM proxy host: Advanced tab

```nginx
# calendar/contacts discovery for phone apps
location = /.well-known/carddav { return 301 /remote.php/dav/; }
location = /.well-known/caldav  { return 301 /remote.php/dav/; }
# large uploads: stream straight through, long timeouts
proxy_request_buffering off;
proxy_read_timeout 3600s;
client_max_body_size 0;
```

Don't leave old redirect rules here (like `return 301 https://other-address...`): the
login flow follows them and fails in confusing ways. See [troubleshooting](08-troubleshooting.md).

## Show an existing folder inside Nextcloud

The compose file mounts `${FILES}` at `/files`. Enable the **External storage** app, then
Administration → External storage → *Local*, path `/files`, folder name `Files`.

If you add files to that folder *outside* Nextcloud (SMB, rsync, another app), Nextcloud
won't see them until it rescans:

```bash
occ files_external:option 1 filesystem_check_changes 1   # 1 = the mount's ID
```

…and add a TrueNAS cron job every 15 minutes:

```bash
docker exec nextcloud occ files:scan --path='YOUR_USER/files/Files' -q
```

## Phone and desktop apps

Server address: `https://cloud.yourdomain.com`. The iOS app can't change an account's
server, so to switch addresses add a new account, then remove the old one (files stay on the server).
