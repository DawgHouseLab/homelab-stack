# 9. Books (optional)

Someone opens a page, picks a book, and it shows up on their Kindle. Nobody has to approve it.
Audiobooks work the same way, but play on a phone.

## The flow

1. **Shelfmark**: search for a book and press **Download**.
2. It saves the file to `ingest/<username>`.
3. **Calibre-Web Automated** (CWA) imports it, repairs the EPUB so Amazon accepts it, and adds the cover and details.
4. CWA emails it to the Kindle of the user with that same name, about 5 minutes later by default.

You can also skip Shelfmark: drop any DRM-free book into `ingest/<username>` and steps 3 and 4 still happen.
A book dropped straight into `ingest/` goes to **every** user with auto-send on.

## Audiobooks

In Shelfmark, switch the search to audiobooks. Downloads land in `tank/data/audiobooks` as `Author/Title`, and
**Audiobookshelf** picks them up. You can also copy files there yourself, for example from
[LibriVox](https://librivox.org) (free, public domain). They don't go through the Kindle steps.

One shared library serves everyone, and each person's login keeps their own place in each book.

**On an iPhone**, the official app is a TestFlight beta that is usually full, so use an App Store one.
[plappa](https://apps.apple.com/app/plappa/id6475201956) and others connect with your server address and login.

## Where books come from

Shelfmark ships with no sources, so searches show book details but nothing to download until you add one
in its settings. Only use sources that give you the right to the book.

Without any source, the drop folder still works well for DRM-free books, such as
[Standard Ebooks](https://standardebooks.org), [Project Gutenberg](https://www.gutenberg.org) and stores
that sell DRM-free. Library loans (Libby) and Kindle purchases are locked to their own apps and can't go through here.

## Set it up

1. **Folders**, all owned by your `PUID`/`PGID`: in `tank/data`, create `books/ingest`, `books/library`, `audiobooks` and
   `podcasts`. In `tank/apps`, create `audiobookshelf/config` and `audiobookshelf/metadata`.
2. **Deploy** the `books` stack in Dockge.
3. **Names:** add NPM proxy hosts for `books.yourdomain.com` → `NAS_IP:8084`,
   `library.yourdomain.com` → `NAS_IP:8083` and `audiobooks.yourdomain.com` → `NAS_IP:13378`
   ([how](02-dns-and-https.md#proxy-hosts)). Audiobookshelf needs **Websockets support** on.
4. **Lock all three apps right away:**
   - Shelfmark has no login at first. Create your admin account in **Settings → Users & Requests**, then
     choose **Local** in **Settings → Security**.
   - CWA starts as `admin` / `admin123`. Change that password.
   - Audiobookshelf asks you to create its first account when you open it.
5. **Mail, in CWA:** Admin → Edit Email Server Settings. For Gmail: `smtp.gmail.com`, port `587`, STARTTLS, and a
   [Google app password](https://myaccount.google.com/apppasswords), not your normal one.
6. **Amazon:** in *Manage Your Content and Devices → Preferences → Personal Document Settings*, copy the
   Kindle's `@kindle.com` address and add your Gmail address to the approved senders.
7. **A user for each reader, with the same username in both apps:**
   - In CWA: put their `@kindle.com` address in the eReader field and tick
     **Automatically send new books to my eReader(s)**.
   - In Shelfmark: a normal (non-admin) user.
8. **No approvals:** in Shelfmark's **Settings → Users & Requests**, leave **Enable Requests** off. Everyone can then
   download without asking. Turn it on later if you want to approve things.
9. **Audiobookshelf:** add a *Books* library on `/audiobooks` (and a *Podcasts* one on `/podcasts` if you want it),
   then a user for each listener.

**Check:** drop a free EPUB into `ingest/<username>`. It should appear in CWA's library within a minute or two
and on the Kindle soon after.

## Good to know

- **Usernames must match.** If CWA has no user with the folder's name, the book is imported but not sent.
  CWA's log says so.
- **Ingest is a drop zone, not storage.** Files are deleted from it after import. Keep your own copies elsewhere.
- **Backups:** the library sits in `tank/data`, which this setup doesn't copy off-site. Add
  `books/library` to a Cloud Sync task if you'd miss it.
- **Email limit:** Amazon takes up to 50 MB per email, and Gmail only sends about 25 MB. Novels are far
  smaller; for big illustrated books use [Send to Kindle](https://www.amazon.com/sendtokindle) in a browser.
