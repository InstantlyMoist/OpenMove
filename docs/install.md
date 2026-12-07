# Installing OpenMove

OpenMove runs next to the stock reMarkable software. It doesn't replace the OS, and
`uninstall.sh` puts everything back.

Tested on a reMarkable Paper Pro Move with OS 3.29.1. Other OS versions will probably work.
Other models won't without changes (the screen size and input devices are hard-coded).

## 1. Turn on developer mode

You need SSH access to the tablet.

1. **Sync your notebooks first.** On the Paper Pro family, turning on developer mode
   **factory-resets the tablet**.
2. Settings → General → Software → Advanced → Developer mode.
3. Connect the USB cable. The tablet is now at `10.11.99.1`. The root password is shown
   on the same settings screen.

```sh
ssh root@10.11.99.1        # should give you a shell
```

Add an SSH key (`ssh-copy-id root@10.11.99.1`) so the scripts don't ask for the password each time.

## 2. Get the files

Download the latest `openmove-<version>-aarch64.tar.gz` from
[Releases](https://github.com/InstantlyMoist/OpenMove/releases), unpack it and run the deploy
script from that folder (macOS or Linux, with the tablet on USB):

```sh
tar xzf openmove-0.1.0-aarch64.tar.gz && cd openmove-0.1.0-aarch64
scripts/deploy.sh             # copy everything and install the services
scripts/deploy.sh --default   # same, and make OpenMove the startup screen
```

Over Wi-Fi instead of USB: `RM_HOST=root@192.168.1.23 scripts/deploy.sh`. Updating later is the
same: unpack the new release and run `scripts/deploy.sh` again. Your settings and data stay.

To build it yourself instead, see [building.md](building.md).

## 3. First start

On the tablet, either:

- hold three fingers on the screen for a second in the reMarkable interface, or
- run `systemctl start rmshell` over SSH.

On the home screen, tap Set your location (top right) and search for your city. That
sets the weather, the clock's time zone, the night sky and the air quality.

To get back to your notebooks, swipe down from the top-right corner and tap Notebooks, or open
System → Open the reMarkable app.
The three-finger hold brings you back to OpenMove.

## 4. Optional extras

These are separate because they're big or have their own licences:

| Extra | Command | Size |
|---|---|---|
| Offline AI (chat, summaries, stories) | `scripts/build-llama.sh` then `scripts/fetch-models.sh` | ~1.4 GB |
| Stockfish chess engine | `scripts/build-stockfish.sh` | ~80 MB |
| Doom (Freedoom data) | `scripts/fetch-freedoom.sh` (from source: `rmdoom/build.sh` first) | ~30 MB |
| News sources | `scripts/news.sh world tech` | tiny |

The release includes Doom. llama.cpp and Stockfish still have to be built, with the environment
from [building.md](building.md).

## Updating

On the tablet: Settings → Data & about → About → Check for updates. It asks GitHub for the latest
release over Wi-Fi and shows the version and the release notes. Tap Install to download it,
check its SHA-256 checksum, unpack it and replace the launcher (and the news add-on, if it is
installed). The launcher restarts when it is done. Nothing is checked or installed by itself; the
setting "Check for updates weekly" (off by default) only shows a notice in Settings when a newer
version exists.

Your settings, saved data, `config.json`, `p2000.conf`, `ai.conf` and news sources are not touched.
The AI models, Stockfish and Doom files are not part of an update either.

The previous version is kept in `/home/root/rmshell/rollback/` (binary and QML). To go back:

```sh
ssh root@10.11.99.1 'sh /home/root/rmshell/self-update.sh --rollback'
```

If something fails, the screen says why (no Wi-Fi, GitHub's rate limit, a checksum mismatch). A
log of the last installation is in `/home/root/rmshell/self-update.log`. You can always update
the old way instead: unpack the release on your computer and run `scripts/deploy.sh`.

The first release that can update itself this way is the one after 0.1.0; from 0.1.0 use deploy.sh once.

## After a reMarkable OS update

An OS update installs a fresh system partition, which removes OpenMove's systemd services.
Your apps, settings and data in `/home/root` stay. To get the launcher back:

```sh
ssh root@10.11.99.1 'sh /home/root/rmshell/install.sh && sh /home/root/rmnews/install.sh'
```

To avoid surprises, turn off automatic updates (Settings → General → Software in the
reMarkable interface).

## Uninstall

```sh
ssh root@10.11.99.1 'sh /home/root/rmshell/uninstall.sh; sh /home/root/rmnews/uninstall.sh'
ssh root@10.11.99.1 'rm -rf /home/root/rmshell /home/root/rmnews'   # also remove the files and your app data
```
