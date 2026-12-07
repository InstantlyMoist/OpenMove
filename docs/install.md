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

There are no prebuilt releases yet, so you build it yourself. It takes a few minutes; the
build environment is in [building.md](building.md).

```sh
git clone https://github.com/InstantlyMoist/OpenMove && cd OpenMove
scripts/sysroot.sh            # copy the Qt libraries from your tablet (needs the USB connection)
rmshell/build.sh && rmnews/build.sh
scripts/deploy.sh             # copy everything and install the services
scripts/deploy.sh --default   # same, and make OpenMove the startup screen
```

Over Wi-Fi instead of USB: `RM_HOST=root@192.168.1.23 scripts/deploy.sh`.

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
| Doom (Freedoom data) | `rmdoom/build.sh` then `scripts/fetch-freedoom.sh` | ~30 MB |
| News sources | `scripts/news.sh world tech` | tiny |

Building llama.cpp and Stockfish needs the build environment from [building.md](building.md).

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
