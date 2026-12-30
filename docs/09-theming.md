# 9. Matching themes (optional)

Give your apps one look. None of this adds a container, and all of it is easy to undo.

| App | How | Undo |
|---|---|---|
| Jellyfin | Custom CSS box | Clear the box |
| Nextcloud | Built-in theming settings | Reset each field |
| Radarr, Sonarr, Prowlarr, qBittorrent, Seerr | NPM adds a style file to the page | Remove two lines in NPM |
| Authelia | `logo.png` in its assets folder | [docs/02](02-dns-and-https.md#your-own-logo-on-the-sign-in-page-optional) |

I leave TrueNAS, Dockge and NPM alone on purpose: they're what you'd use to fix a theme that breaks.

## Radarr, Sonarr, Prowlarr, qBittorrent and Seerr

These have no custom style box, so NPM adds one line to each page that loads a style file from
[`stacks/network/snippets/theme`](../stacks/network/snippets/theme). It only applies when you open the app
by its domain name, not by `NAS_IP:port`.

1. Get the new `snippets/theme` folder onto the NAS, next to the Authelia snippets. NPM already sees it as
   `/snippets/theme`.
2. Pick your colors in [`colors.css`](../stacks/network/snippets/theme/colors.css). Every app follows it.
3. In NPM, edit the app's proxy host → **Advanced** (the gear). Use `arr.conf` for Radarr, Sonarr and
   Prowlarr, `qbittorrent.conf` for qBittorrent, and `seerr.conf` for Seerr.

**App behind Authelia:** add the two marked lines to what's already there:

```nginx
include /snippets/authelia-location.conf;
include /snippets/theme/files.conf;            # add
location / {
    include /snippets/authelia-authrequest.conf;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection $http_connection;
    include conf.d/include/proxy.conf;
    include /snippets/theme/arr.conf;          # add
}
```

**App without Authelia** (Seerr, for example), when the box is empty:

```nginx
include /snippets/theme/files.conf;
location / {
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection $http_connection;
    include conf.d/include/proxy.conf;
    include /snippets/theme/seerr.conf;
}
```

Save, check the host still says **Online**, and refresh the app. Do one app first, then the rest.

Good to know:
- **Color changes show on refresh.** After editing a `.conf` file instead, open and save the proxy host again.
- **A big app update can shift things.** If a page looks wrong, remove the two lines and you're back to normal.
- **Your own logo:** put `logo.png` in the same folder and add this to the end of `seerr.css`:
  `img[src*="logo_"]{content:url(logo.png);object-fit:contain}`

Tested with Radarr 7.1, Sonarr 4.0, qBittorrent 5.3 and Seerr 3.5 (December 2026).

## Jellyfin

Dashboard → **Branding** → **Custom CSS**. I use [NeonFin](https://github.com/CuevasTech/NeonFin), a free
theme made for Jellyfin 12, with my own colors and logo added under it. Its README covers both.

- **Paste the theme's code instead of its `@import` line** if you want it to stay exactly the version you
  tested. The one-line version loads whatever is newest from another site every time.
- **It reaches browsers and Jellyfin's own phone apps.** TV apps with their own design ignore it.
- **Library pictures work everywhere.** Libraries → ⋮ → Edit images replaces the default tiles, TV apps included.

**Preview thumbnails while you scrub:** turn on *trickplay image extraction* in each library's settings. Under
Dashboard → Playback → Trickplay, turn on hardware decoding and *key frames only*, and set the priority to Idle.
They're made overnight, once per video, and use no extra memory afterwards.

## Nextcloud

Administration → **Theming**: name, colors, logo, background and tab icon. Nothing to install.
