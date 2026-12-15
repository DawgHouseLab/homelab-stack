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
