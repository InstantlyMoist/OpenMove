# Offline Wikipedia

The **Offline Wikipedia** app (`app:OfflineWiki`, All apps > Know > Read & learn) reads Wikipedia on the
tablet without a connection. Nothing is bundled: the app downloads the reader and one Wikipedia file only
after you tap a choice on its install screen.

## What it installs

- **kiwix-tools 3.8.2**, the official static aarch64 build (`kiwix-tools_linux-aarch64-musl-3.8.2.tar.gz`)
  from `https://download.kiwix.org/release/kiwix-tools/`. About 20 MB. It is unpacked into the wiki folder,
  which gives `kiwix-serve`.
- **One Wikipedia file (ZIM)** from `https://download.kiwix.org/zim/wikipedia/`. Pick one of these:

| Choice | File | Size |
|---|---|---|
| English, top articles, intro only | `wikipedia_en_top_mini_2026-09.zim` | 283 MB |
| English, top articles, full text, no pictures | `wikipedia_en_top_nopic_2026-09.zim` | 2.6 GB |
| English, top articles, full text, with pictures | `wikipedia_en_top_maxi_2026-09.zim` | 6.5 GB |
| English, all articles, intro only | `wikipedia_en_all_mini_2026-09.zim` | 13 GB |
| Dutch, top articles, intro only | `wikipedia_nl_top_mini_2026-10.zim` | 116 MB |
| Dutch, top articles, full text, no pictures | `wikipedia_nl_top_nopic_2026-10.zim` | 546 MB |
| Dutch, top articles, full text, with pictures | `wikipedia_nl_top_maxi_2026-10.zim` | 1.9 GB |
| Dutch, all articles, intro only | `wikipedia_nl_all_mini_2026-04.zim` | 2.4 GB |

Sizes are the ones listed on the Kiwix download page and change when Kiwix publishes a new month. The file
names come from the same listing; check them with `curl -sIL` before a release. A choice is greyed out when the
tablet has no room for it (the file, plus 5 % and 170 MB spare).

## Using it

1. Open **Offline Wikipedia**. Tap **English** or **Dutch**, then one of the four choices.
2. The download shows MB and a percentage. **Pause** keeps what is downloaded and **Continue** resumes it, even
   after a restart. **Cancel** deletes the partial file.
3. When the download is done the reader starts. Type a topic and tap Enter to search. Tap a result to read it in
   the Browser. **Main page** opens the start page, **Random** opens a random article.
4. **Manage** lists the installed files, with **Remove** for each one and **Remove everything**. **Add another
   download** gets another file.

The reader (`kiwix-serve`) runs on `127.0.0.1` port 8095 while the app is open. It stops when you leave the app,
except while you read an article in the Browser, so links inside the article keep working. It stops the next
time you leave the app from the Browser or the app itself.

Files live in `/home/root/rmshell/wiki/`: `kiwix-serve`, `kiwix-manage`, `kiwix-search` and the `*.zim` files.
The config key `offlineWiki.dir` changes that folder (used for testing with a demo folder).

## Licences

- **Wikipedia article text** is licensed under **CC BY-SA 4.0** (Creative Commons Attribution-ShareAlike). The
  ZIM files are made by Kiwix from Wikipedia. Credit Wikipedia, and keep the same licence on changed copies.
- **Kiwix tools** (`kiwix-serve`, `kiwix-manage`, `kiwix-search`) are licensed under **GPL-3.0**. Source code:
  `https://github.com/kiwix/kiwix-tools`.
- Nothing from Kiwix or Wikipedia is stored in the OpenMove repository. The app downloads them from the official
  Kiwix server when the user asks.

## Notes for developers

- Pure logic (catalog, sizes, URLs, parsing of `/search` and `/catalog/v2/entries`) is in
  `rmshell/qml/OfflineWiki.js`, tested by `tests/offlinewiki.test.js`.
- kiwix-serve 3.8 endpoints used: `/search?pattern=...&format=xml&start=...&pageLength=...` (RSS results),
  `/catalog/v2/entries` (book names), `/content/<book>/` (main page) and `/random?content=<book>` (redirects to a
  random article). Articles are at `/content/<book>/<path>`.
- A download is resumable: `FileDownload` writes `<file>.part` and renames it when complete. The kiwix-tools
  archive is removed after it is unpacked.
- kiwix-serve is started through `/bin/sh`, so its pid goes to `wiki/serve.pid`. That lets a later visit stop it,
  even when a new page instance started it.
- To update kiwix-tools, change `KIWIX_VERSION` in `OfflineWiki.js` and check the URL with `curl -sIL`.
