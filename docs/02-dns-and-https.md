# 2. DNS, domain and HTTPS

Goal: every app at `https://<app>.yourdomain.com` with a real certificate, at home and away,
**without opening any ports**.

## Pi-hole (on a Raspberry Pi)

Pi-hole is the home network's DNS server (set it as the DNS in your router's DHCP settings).
Running it with Unbound makes it a full recursive resolver, so no third-party DNS sees your lookups.

## Buy a domain

Cloudflare Registrar sells at cost (a `.com` was about $11/year) and includes the DNS API we need.
Turn on auto-renew. Then, in the domain's settings:
- **DNSSEC**: on (one click when Cloudflare is the registrar).
- **Email security**: DNS → Settings → Email Security → "domain not used to send email" adds
  SPF/DKIM/DMARC records so nobody can spoof `@yourdomain.com`.
- **CAA record**: `0 issue "letsencrypt.org"` so only Let's Encrypt can issue certificates for you.
- **Don't add A/CNAME records.** The domain stays invisible on the internet. Ignore the
  "visitors cannot reach yourdomain.com" warnings.

## Cloudflare API token

My Profile → API Tokens → Create Token → **Edit zone DNS** template →
Zone Resources: *Include → Specific zone → yourdomain.com*. It can only edit DNS on that one domain.
Copy it once and keep it in your password manager.

## Wildcard certificate in Nginx Proxy Manager

NPM admin (`http://NAS_IP:81`) → Certificates → Add → **Let's Encrypt via DNS**:
- Domains: `*.yourdomain.com` and `yourdomain.com`
- DNS provider: Cloudflare
- Credentials: `dns_cloudflare_api_token=YOUR_TOKEN` (keep the `=`, no spaces)

NPM renews it automatically about a month before it expires.

## Point all the names at the NAS (Pi-hole)

One rule sends every `*.yourdomain.com` lookup to the NAS. On Pi-hole v6 this setting can't
be changed from the web page; run it on the Pi:

```bash
sudo pihole-FTL --config misc.dnsmasq_lines '["address=/yourdomain.com/192.168.1.10"]'
dig +short jellyfin.yourdomain.com @127.0.0.1   # should print the NAS IP
```

(If `misc.dnsmasq_lines` already has entries, include them in the list or they'll be replaced.)

## Proxy hosts

For each app: NPM → Hosts → Proxy Hosts → Add
- Domain: `jellyfin.yourdomain.com` → `http://NAS_IP:8096`
- Turn on **Websockets support** and **Block common exploits**
- SSL tab: pick the wildcard certificate, turn on **Force SSL** and **HTTP/2**

Apps on the Pi (Homebridge, Pi-hole's web page) work too: just forward to the Pi's IP.

## Apps that need to be told their new address

| App | Setting |
|---|---|
| Homepage | Add the name to `HOMEPAGE_ALLOWED_HOSTS` (else "Host validation failed") |
| Nextcloud | `occ config:system:set trusted_domains N --value=cloud.yourdomain.com` |
| Grafana | `GF_SERVER_ROOT_URL=https://grafana.yourdomain.com` (alert links) |
| Seerr | Settings → General → Application URL (notification links) |
| ntfy | `NTFY_BASE_URL`, and it **must match** what your phone subscribes with (see stacks/alerts) |

## Single sign-on (Authelia)

Optional: one sign-in page, with your password plus a **passkey** (Face ID / Touch ID), in front of the
admin apps. Sign in once and you stay signed in for a month on that device (one day without *Remember me*).

What to protect: the admin apps (Dockge, TrueNAS, Grafana, Uptime Kuma, What's Up Docker, Pi-hole,
Homebridge, Jellystat, the *arr apps, qBittorrent, NPM). Leave out apps with their own phone apps or
clients (Jellyfin, Nextcloud, ntfy, Seerr) and Homepage. Homepage widgets talk to the apps directly
by IP and port, so they keep working either way.

1. **Start Authelia.** Create the [`auth`](../stacks/auth) stack with its `.env` filled in except `ADMIN_HASH`,
   and deploy. Open the container's terminal in Dockge, run `authelia crypto hash generate argon2`,
   and type your password twice. Put the `Digest` value in `.env` as `ADMIN_HASH='$argon2id$...'`
   (single quotes) and deploy again.
2. **Add the sign-in page** in NPM: a proxy host `auth.yourdomain.com` → `NAS_IP:9091`, using the wildcard
   certificate and **Force SSL**.
3. **Give NPM the snippets.** The `network` stack mounts [`stacks/network/snippets`](../stacks/network/snippets)
   at `/snippets`. Change the IP in `authelia-location.conf` to your NAS, then redeploy the network stack.
4. **Sign in and add your passkey** at `https://auth.yourdomain.com` → Settings → Two-factor → WebAuthn.
   It asks for a one-time code first: read it with `cat /config/notification.txt` in the Authelia terminal.
   Do this **before** protecting Dockge, or you can't reach that terminal.
5. **Protect each app.** In NPM, edit the proxy host → **Advanced** and paste the block from
   [`protected-host.txt`](../stacks/network/snippets/protected-host.txt). Do NPM's own host last; if anything
   goes wrong, NPM's admin page is always at `http://NAS_IP:81`.

Notes:
- Only names under your domain can use the sign-in. Old names like `app.localdomain` stop working for protected apps.
- Uptime Kuma and the HTTPS checks follow the redirect to the sign-in page, so for protected apps they
  confirm Authelia and NPM are up. Point a monitor at `http://NAS_IP:port` to check the app itself.
- Forgot your password? Run the hash command again, replace the user's `password:` line in
  `${APPDATA}/authelia/users_database.yml`, and restart the container.

