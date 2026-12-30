# 4. Media stack

## The flow

1. **Seerr**: you (or family) request a movie or show. Log in with your Jellyfin account.
2. **Radarr / Sonarr**: they pick the best release and send it to the download client.
3. **Prowlarr**: manages your indexers (search sources) and syncs them to Radarr/Sonarr.
4. **qBittorrent** downloads, **only through the VPN** (Gluetun).
5. Radarr/Sonarr hardlink the finished file into `media/` with a clean name.
6. **Jellyfin** streams it. **Jellystat** keeps viewing stats.
7. **Recyclarr** keeps quality profiles in sync with the [TRaSH Guides](https://trash-guides.info/).

## What goes through the VPN (and what shouldn't)

| App | VPN? | Why |
|---|---|---|
| qBittorrent | **Yes, always** | It shares Gluetun's network. If the VPN drops, it has no internet at all |
| Prowlarr | Searches only, optional | Add an *HTTP proxy* in Prowlarr → Settings → Indexers: host `gluetun`, port `8888`, tag `vpn`; tag the indexers you want proxied |
| Radarr, Sonarr, Seerr, Jellyfin | No | They talk to metadata services (TMDB, TVDB) that often block VPN addresses, and Jellyfin needs your real connection for streaming |

Extra safety in qBittorrent: Settings → Advanced → **Network interface = tun0**.

## Connecting the apps

- **Download client** in Radarr/Sonarr: host `gluetun` (qBittorrent lives inside Gluetun's network), port `8080`, category `movies` / `tv`.
- **Root folders**: `/data/media/movies` and `/data/media/tv`.
- **Prowlarr → Settings → Apps**: add Radarr (`http://radarr:7878`) and Sonarr (`http://sonarr:8989`) with their API keys.
- **Seerr**: connect Jellyfin (`http://jellyfin:8096`), Radarr and Sonarr.
- **Jellystat**: point it at Jellyfin with a Jellyfin API key.

Containers in the same stack can reach each other by name (`radarr`, `gluetun`, ...).

## Notifications

All three send to your **Media** feed ([docs/06](06-monitoring-alerts.md#three-feeds)).

**Radarr and Sonarr** → Settings → Connect → **+** → **ntfy.sh**: server `http://NAS_IP:8093`, your topic,
*On File Import*, *On File Upgrade* and *On Manual Interaction Required*. Set **Click Url** to
`https://jellyfin.yourdomain.com` so tapping "downloaded" opens Jellyfin. For an emoji, set the tag to
`clapper` (🎬) in Radarr and `tv` (📺) in Sonarr.

**Seerr** → Settings → Notifications → **ntfy**: server `http://NAS_IP:8093`, your topic, tag `popcorn` (🍿).
Useful types: *Media Available* (ready to watch), *Media Failed*, *Request Pending*.
Leave *Auto-approved* off or you'll get pinged for every request you make yourself.
Also set Settings → General → **Application URL** so tapping a notification opens Seerr.
Set Settings → Jellyfin → **External URL** to `https://jellyfin.yourdomain.com` too. Seerr uses it
for the link in *Media Available* notifications and its "Play" buttons, so an old or local
address there breaks those links.

## Your own intro before movies (optional)

Play a short clip, like a studio logo, before each movie:

1. Make a folder that isn't part of a Jellyfin library, such as `${DATA}/media/intros`, and put your clip
   in it. Jellyfin sees it as `/data/media/intros`.
2. Jellyfin → Dashboard → Plugins → **Local Intros** (made by the Jellyfin team) → install, then restart Jellyfin.
3. In the plugin's settings, set the folder to `/data/media/intros`, turn on **movies only** if you don't
   want it before every episode, then load the intros and save.
4. Start a movie from the beginning.

Good to know:
- **Your app has to support it.** Jellyfin's web player does. Infuse doesn't play intros, and some apps have a
  *Cinema Mode* setting to turn on.
- **On Jellyfin 12, use Local Intros.** When I set this up (December 2026), the similar *Cinema Mode* plugin
  didn't support version 12 yet.
- **A format most devices play directly:** H.264 video in an `.mp4`, with AC-3 5.1 audio plus an AAC stereo
  track. 23.976 fps matches most movies, so the TV is less likely to switch modes between the two.
- **Keep it quiet.** Movies are mixed lower than most clips; about -23 LUFS is a good start.
