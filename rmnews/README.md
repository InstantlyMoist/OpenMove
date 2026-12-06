# rmnews — "The Daily Move" news document for reMarkable OS

A pinned document called **The Daily Move** in the library, rebuilt from RSS feeds every
hour, two minutes after boot, and right after the tablet wakes up. It is a 4-page PDF laid out for the
Paper Pro Move screen (954x1696), using the tablet's own fonts (EB Garamond + Noto Sans).

- `rmnews.cpp`: generator (Qt 6 from the stock OS: QtNetwork + QPdfWriter, no extra deps). Keeps
  the previous edition if no feed is reachable, writes atomically, always exactly 4 pages (xochitl
  keeps a page list per document).
- `feeds.conf`: `Name|URL|max stories`. Edit it on the tablet at `/home/root/rmnews/feeds.conf`;
  it takes effect on the next refresh (or run `systemctl start rmnews`).
- `install.sh` / `uninstall.sh`: run on the tablet from `/home/root/rmnews`. **Re-run install.sh after a
  reMarkable OS update** (updates replace the system partition, which holds the systemd units).
  `/etc` on reMarkable OS is a tmpfs overlay, so the installer writes the units into the real `/etc`
  through a bind mount of the briefly-remounted rootfs.
- Document id: `b4a3107c-96fe-4562-b1d7-65a7c96844f9` in `~/.local/share/remarkable/xochitl/`.

Build (Lima VM `rmbuild`, against the stock OS's Qt copied to `/srv/rootfs/opt/vendor/usr/lib`):

    g++ -O2 -std=c++17 -I$Q -I$Q/QtCore -I$Q/QtGui -I$Q/QtNetwork -L$V -Wl,--allow-shlib-undefined \
        rmnews.cpp -o rmnews -lQt6Core -lQt6Gui -lQt6Network
    patchelf --set-interpreter /lib/ld-linux-aarch64.so.1 --remove-rpath rmnews

Logs: `journalctl -u rmnews`. Note: hnrss.org fails the TLS handshake with the stock OpenSSL; use
`https://news.ycombinator.com/rss`.
