# 3. Remote access (Tailscale)

Tailscale gives your own devices a private, encrypted path home. Nothing is exposed to the
internet, and only traffic headed for your home network goes through it. Your normal browsing
doesn't.

## On the NAS

The `network` stack runs Tailscale with `TS_ROUTES=<your LAN subnet>`, which lets your phone
reach every device at home, not just the NAS. After the first start:
1. Tailscale admin → Machines → the NAS → **Edit route settings** → approve the subnet.
2. Disable key expiry for the NAS so it never logs itself out.

## DNS: make your domain names work away from home

Tailscale admin → DNS:
- **Global nameserver**: your Pi-hole's IP, with **Override DNS servers** on.

Now, whenever Tailscale is connected, your devices ask Pi-hole (through the tunnel), get the
NAS address for `*.yourdomain.com`, and reach it through the approved subnet route. Bonus:
ad blocking on the go.

## Phone: only use Tailscale when away

Tailscale app → Settings → **VPN On Demand**: connect on cellular and on Wi-Fi *except* your
home network(s). iOS handles this itself; the app doesn't need to stay open.

At home, Tailscale is off and everything goes straight through Pi-hole. Away, it connects
automatically. Same addresses either way.

Use your domain names in phone apps (Nextcloud, ntfy), **not** `*.ts.net` names: those only
work while Tailscale is on, so they'd break at home once On Demand switches it off.

## Testing

Turn off Wi-Fi on your phone, wait a few seconds for Tailscale to connect, and open
`https://home.yourdomain.com`. Then turn Wi-Fi back on: Tailscale should disconnect and
the page should still load.
