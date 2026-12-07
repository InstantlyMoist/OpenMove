# Installing OpenMove from Windows

You don't need WSL, Git Bash or anything else extra. Windows 10 and 11 come with `ssh`. You send the release
to the tablet over that connection, and the tablet installs it itself. It takes about five minutes.

Use **Command Prompt**, not PowerShell. Command Prompt's `<` sends a file to the tablet byte for byte; Windows
PowerShell can damage files sent this way. (`scp` works too, `scp file root@10.11.99.1:/home/root/`, but the commands
below need nothing else and work on every Windows version.)

OpenMove runs next to the stock reMarkable software and can be removed again (see the end).

## 1. Turn on developer mode

1. **Sync your notebooks first.** On the Paper Pro family, turning on developer mode
   **factory-resets the tablet**.
2. On the tablet: Settings → General → Software → Advanced → Developer mode.
3. Connect the tablet to your PC with the USB cable. The tablet is now at `10.11.99.1`. The root
   **password** is shown on the same settings screen. Keep that screen handy.

## 2. Check that Windows has ssh

Open **Command Prompt**: Start menu, type `cmd`, press Enter. Then type:

```bat
ssh -V
```

If it prints a version (`OpenSSH_for_Windows_...`), you're set. If it says *"'ssh' is not recognized"*:
Settings → System → Optional features → **Add a feature** → **OpenSSH Client** → Install. Then close Command Prompt
and open it again.

Test the connection:

```bat
ssh root@10.11.99.1
```

- The first time it asks *"Are you sure you want to continue connecting (yes/no)?"*. Type `yes` and press Enter.
- Then it asks for the password from step 1. **Nothing appears while you type it.** That's normal. Press Enter.
- You should see a prompt like `root@imx93-chiappa:~#`. Type `exit` to leave.

## 3. Download the release

From the [Releases page](https://github.com/InstantlyMoist/OpenMove/releases/latest), download
**`openmove-<version>-aarch64.tar.gz`**, for example `openmove-0.5.1-aarch64.tar.gz`. You don't need the other files.
Leave it in your **Downloads** folder. You don't have to unpack it.

## 4. Send it over and install

In Command Prompt, go to your Downloads folder:

```bat
cd %USERPROFILE%\Downloads
```

Send the release to the tablet. It asks for the password, then takes a few seconds and prints nothing. Change
`0.5.1` if you downloaded a newer version:

```bat
ssh root@10.11.99.1 "cat > /home/root/openmove.tar.gz" < openmove-0.5.1-aarch64.tar.gz
```

Install it (the same line for every version):

```bat
ssh root@10.11.99.1 "cd /home/root && rm -rf openmove-*-aarch64 && tar xzf openmove.tar.gz && sh openmove-*-aarch64/rmshell/self-update.sh --default && rm -rf openmove-*-aarch64 openmove.tar.gz"
```

It ends with `self-update: done`, and the tablet switches to OpenMove's home screen a few seconds later.

`--default` makes OpenMove the screen the tablet starts in. Leave `--default` out to keep the reMarkable home screen
as the start screen. You then open OpenMove with the three-finger hold.

## 5. First start

See [install.md, step 3](install.md#3-first-start) for the first start. Settings → Phone page lets you
set up the rest from your phone or PC browser.

These are installed from the tablet itself, with no PC needed:

- **Full-page browsing** (Chromium): Browser → settings.
- **Headphone audio** (music, radio, browser sound): Settings → Bluetooth, or the Music app.
- **Game Boy games**: the Game Boy app → Get free games. You can also copy your own (step 6).

## 6. Copying files to the tablet later

Send any file the same way: `cat > "<where on the tablet>"`, then `<` and the file on your PC. For example, a Game
Boy game from your Downloads folder:

```bat
ssh root@10.11.99.1 "cat > '/home/root/rmshell/gb/roms/My Game.gbc'" < "My Game.gbc"
```

Then tap **Rescan** in the Game Boy app. Music works the same way: MP3s go to `/home/root/rmshell/music/`.

### Doom (optional)

Download `freedoom-0.13.0.zip` from the [Freedoom releases](https://github.com/freedoom/freedoom/releases) and
unpack it in Explorer (right-click → Extract All). Then:

```bat
ssh root@10.11.99.1 "mkdir -p /home/root/rmshell/doom && cat > /home/root/rmshell/doom/freedoom1.wad" < freedoom-0.13.0\freedoom1.wad
ssh root@10.11.99.1 "cat > /home/root/rmshell/doom/freedoom2.wad" < freedoom-0.13.0\freedoom2.wad
```

The Doom engine itself is in the release. Send the release again (the first command of step 4), then:

```bat
ssh root@10.11.99.1 "cd /home/root && tar xzf openmove.tar.gz && cp openmove-*-aarch64/rmdoom/rmdoom rmshell/doom/ && chmod +x rmshell/doom/rmdoom && rm -rf openmove-*-aarch64 openmove.tar.gz"
```

The offline AI models are a big download made with a bash script (`scripts/fetch-models.sh`). On Windows, run it
from WSL or Git Bash, or see [ai.md](ai.md).

## Updating

Update on the tablet itself: Settings → Data & about → About → **Check for updates**. You don't need the PC.

## Uninstalling

```bat
ssh root@10.11.99.1 "sh /home/root/rmshell/uninstall.sh; sh /home/root/rmnews/uninstall.sh"
```

## Troubleshooting

| You see | Do this |
|---|---|
| `'ssh' is not recognized` | Install the OpenSSH Client (step 2), then reopen Command Prompt. |
| `Connection timed out` | Check the USB cable, wake the tablet up, check that developer mode is on. Unplug the cable and plug it in again. Windows needs a few seconds to set up the USB network. |
| `Permission denied` | Wrong password. It's on the developer mode screen, and capital letters matter. |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | The tablet was reset, so it has a new key. Run `ssh-keygen -R 10.11.99.1` and connect again. |
| `The system cannot find the file specified` | You're not in the Downloads folder (`cd %USERPROFILE%\Downloads`), or the version in the file name differs. Check with `dir *.tar.gz`. |
| `gzip: invalid magic` or `tar: short read` | The file was damaged on the way: you used PowerShell instead of Command Prompt, or the download didn't finish. Download it again and redo step 4 in Command Prompt. |
| No home screen after `done` | The log is in `/home/root/rmshell/self-update.log` (`ssh root@10.11.99.1 "cat /home/root/rmshell/self-update.log"`). |

Over Wi-Fi instead of USB: use the tablet's Wi-Fi address instead of `10.11.99.1` in every command.
