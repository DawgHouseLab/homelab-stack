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

### Your own logo on the sign-in page (optional)

Put these in `${APPDATA}/authelia/assets` on the NAS, then refresh the page:

- `logo.png`: replaces the Authelia logo. A transparent background looks best.
- `favicon.ico`: the browser tab icon.

Delete a file to get the original back.

Authelia always shows the logo 64 pixels wide, which is too small for a logo with a name in it. To make it
bigger, paste this into the **Advanced** tab of the `auth.yourdomain.com` proxy host in NPM:

```nginx
location = /custom-logo.css {
  default_type text/css;
  add_header Cache-Control "public, max-age=3600";
  return 200 'img[alt="Logo"]{width:min(260px,32vh)!important;height:auto;margin-bottom:1rem}';
}
sub_filter '</head>' '<link rel="stylesheet" href="/custom-logo.css"></head>';
sub_filter_once on;
```

It only changes how the page looks. The `32vh` shrinks the logo on short screens so the sign-in button stays
in view. For pixel art, add `image-rendering:pixelated;` to keep the edges sharp.

Already running this stack? Copy the two new lines from [`compose.yaml`](../stacks/auth/compose.yaml)
(`asset_path` and the `mkdir`) and deploy. That signs everyone out once.

If you change Authelia's config yourself, test it in the container's terminal **before** you restart, since a
bad config locks you out of every protected app: `authelia config validate --config /path/to/copy.yml`

### Skip each app's own login (optional)

Behind Authelia, most apps still show their own login page, so you sign in twice. These apps can
trust Authelia instead:

- **Grafana:** add these to the `grafana` service's `environment:` in the `monitoring` stack.
  Grafana then signs you in as your Authelia user, but only accepts that from NPM, so opening port
  3000 directly still asks for the Grafana password.
  ```yaml
      - GF_AUTH_PROXY_ENABLED=true
      - GF_AUTH_PROXY_HEADER_NAME=Remote-User
      - GF_AUTH_PROXY_HEADER_PROPERTY=username
      - GF_AUTH_PROXY_HEADERS=Name:Remote-Name Email:Remote-Email
      - GF_AUTH_PROXY_AUTO_SIGN_UP=true
      - GF_AUTH_PROXY_WHITELIST=172.18.0.2 # NPM's container IP (see below)
      - GF_USERS_AUTO_ASSIGN_ORG_ROLE=Admin
  ```
  Find NPM's IP in its container terminal with `awk '/32 host/ {print f} {f=$2}' /proc/net/fib_trie | sort -u`
  (the address that isn't 127.0.0.1). It stays the same as long as the network stack isn't recreated from scratch.
- **Radarr, Sonarr, Prowlarr:** in each app's `config.xml`, change
  `<AuthenticationMethod>Forms</AuthenticationMethod>` to `External`, then restart the container.
  (Their *Disabled for local addresses* setting doesn't work through a reverse proxy, because they
  treat any request NPM forwards as remote.)
- **qBittorrent:** Options → Web UI → *Bypass authentication for clients in whitelisted IP subnets*,
  with `172.16.0.0/12` (Docker's networks, which includes NPM).
- **Uptime Kuma:** Settings → Security → *Disable Auth*.

The trade-off: with its own login off, an app is also open to anyone on your home network (or tailnet)
who goes to `NAS_IP:port` directly, skipping Authelia. That's fine for these; keep the login on apps that
control the whole server or your network (TrueNAS, Dockge, NPM, Pi-hole, Homebridge).
Homepage widgets use API keys, so they keep working either way.
