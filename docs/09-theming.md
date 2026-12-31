# 9. Matching themes (optional)

Give your apps one look. None of this adds a container, and all of it is easy to undo.

| App | How | Undo |
|---|---|---|
| Jellyfin | Custom CSS box | Clear the box |
| Nextcloud | Built-in theming settings | Reset each field |
| Radarr, Sonarr, Prowlarr, qBittorrent, Seerr, Dockge | NPM adds a style file to the page | Remove two lines in NPM |
| Any app that's down | NPM shows a "be right back" page | Delete one file |
| Any mistyped address | NPM shows a "this dog got lost" page | Delete one file |
| Authelia | `logo.png` in its assets folder | [docs/02](02-dns-and-https.md#your-own-logo-on-the-sign-in-page-optional) |

I leave TrueNAS and NPM alone on purpose: they're what you'd use to fix a theme that breaks. If Dockge's theme
ever misbehaves, open it by `NAS_IP` and its port instead, which always shows the original.

## Radarr, Sonarr, Prowlarr, qBittorrent, Seerr and Dockge

These have no custom style box, so NPM adds one line to each page that loads a style file from
[`stacks/network/snippets/theme`](../stacks/network/snippets/theme). It only applies when you open the app
by its domain name, not by `NAS_IP:port`.

1. Get the new `snippets/theme` folder onto the NAS, next to the Authelia snippets. NPM already sees it as
   `/snippets/theme`.
2. Pick your colors in [`colors.css`](../stacks/network/snippets/theme/colors.css). Every app follows it.
3. In NPM, edit the app's proxy host → **Advanced** (the gear). Use `arr.conf` for Radarr, Sonarr and
   Prowlarr, `qbittorrent.conf` for qBittorrent, `seerr.conf` for Seerr, and
   `dockge.conf` for Dockge (it styles dark mode).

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

Save, check the host still says **Online**, and refresh the app (Ctrl+Shift+R, or Cmd+Shift+R on a Mac). Do one app first, then the rest.

Good to know:
- **Color changes show on refresh.** After editing a `.conf` file instead, open and save the proxy host again.
- **A big app update can shift things.** If a page looks wrong, remove the two lines and you're back to normal.
- **Your own logo:** put `logo.png` in the same folder and add this to the end of `seerr.css`:
  `img[src*="logo_"]{content:url(logo.png);object-fit:contain}`

Tested with Radarr 7.1, Sonarr 4.0, qBittorrent 5.3 and Seerr 3.5 (December 2026).

## A "be right back" page

When an app is restarting or down, visitors get a friendly page with the app's name instead of a plain
"502 Bad Gateway". It checks every 5 seconds and opens the app by itself once it's back.

1. Make sure `down.html` and `down.conf` are in the `snippets/theme` folder on the NAS.
2. Create the file `${APPDATA}/npm/data/nginx/custom/server_proxy.conf` with one line. NPM loads it into every
   proxy host:

   ```nginx
   include /snippets/theme/down.conf;
   ```
3. **Using Authelia?** Remove the `#` from the last line of `snippets/authelia-authrequest.conf`.
4. Check and apply: `docker exec npm nginx -t && docker exec npm nginx -s reload`

To see it, restart an app and open it right away. To undo it, put the `#` back, delete `server_proxy.conf` and
reload again.

Good to know:
- **Your monitoring still works.** Visitors get the real error code, so Uptime Kuma sees the app as down.
- **It can't cover for NPM or the NAS itself.** If those are down, nothing is left to show the page.
- **The buttons** go to `home.yourdomain.com` and `status.yourdomain.com`. Change them near the end of `down.html`.

## A page for mistyped addresses

Type `jellfin.yourdomain.com` and you get "This dog got lost" with a button to Jellyfin, instead of a browser
error. You need the wildcard certificate and DNS from [docs/02](02-dns-and-https.md).

1. Find your certificate's folder name with `docker exec npm ls /etc/letsencrypt/live`. It looks like `npm-1`.
2. In `snippets/theme/lost.conf`, change `yourdomain.com`, and `npm-1` if yours has another number.
3. Copy it to `${APPDATA}/npm/data/nginx/custom/http.conf`. If you already have that file, add this to the end.
4. Check and apply: `docker exec npm nginx -t && docker exec npm nginx -s reload`. If the check fails, delete the
   file again. NPM won't start with a broken one.

To undo it, delete `http.conf` and reload. If your apps use other names, edit the list near the end of `lost.html`.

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
