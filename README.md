# NRL (Noah's Recon Log)

A small screenshot shelf for X11 desktops. NRL sits in a corner of your screen and shows thumbnails of your latest screenshots. Left-click a thumbnail to copy it to the clipboard again, right-click to open it full size, and use **PURGE** to clear the folder.

It works with any screenshot tool that can save files to a folder.

```
┌ RECON LOG  5 CONTACTS ──────────────── LMB COPY · RMB VIEW  [PURGE] ┐
│ ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐               │
│ │  img   │ │  img   │ │  img   │ │  img   │ │  img   │               │
│ └──16:42─┘ └──16:41─┘ └──16:31─┘ └──16:27─┘ └──16:26─┘               │
└──────────────────────────────────────────────────────────────────────┘
```


## How it works

1. **Your screenshot tool saves an image** into the watched folder (`~/Pictures/NRL` by default).

2. **`feed.sh` notices the change.** It uses `inotifywait` to watch the folder, so it reacts the moment a file is written, moved in or deleted. It then lists the newest images and sends them to the panel as JSON. If `KEEP` is set, it also deletes anything older than the newest `KEEP` images.

3. **eww draws the panel.** [eww](https://github.com/elkowar/eww) is a widget engine for X11. The layout is in `eww.yuck` and the styling in `eww.scss`. NRL runs its own eww instance from `~/.config/nrl`, so it won't interfere with any other eww widgets you have.

4. **Clicks run `action.sh`.** Left-click copies the image to the clipboard (`xclip`), right-click opens it in your default image viewer (`xdg-open`), and PURGE moves the folder's images to the trash (`gio trash`) or deletes them, depending on your settings.

5. **The `nrl` command controls it:** toggle, open, close, reload and restart.

Nothing runs on a timer. NRL only does work when the folder changes or you click something.


## Bill of materials

| Part | Package (Debian/Ubuntu) | What it does |
| - | - | - |
| eww | built from source by the installer | Draws the panel |
| jq | `jq` | Turns the file list into JSON for eww |
| inotify-tools | `inotify-tools` | Watches the folder for new screenshots |
| xclip | `xclip` | Copies images to the clipboard |
| file | `file` | Detects image type (PNG/JPEG) for the clipboard |
| gio | `libglib2.0-bin` | Moves purged images to the trash |
| xdg-open | `xdg-utils` | Opens images in your default viewer |
| find, sort, coreutils | `findutils`, `coreutils` | Lists and sorts screenshots |
| Rust toolchain | `rustup` (or from rustup.rs) | Builds eww (only needed once) |
| eww build libraries | `git build-essential pkg-config libgtk-3-dev libpango1.0-dev libglib2.0-dev libcairo2-dev libgdk-pixbuf-2.0-dev libdbusmenu-gtk3-dev` | Needed to compile eww |
| A screenshot tool | your choice | Produces the images |
| A compositor (optional) | e.g. `picom` | Only needed for a see-through background |


**Requirements:** an X11 session (i3, bspwm, Openbox, XFCE, KDE or GNOME on X11, etc.). Wayland isn't supported. The installer installs packages automatically on Debian and Ubuntu. On other distros, install the packages above yourself and run it with `--no-deps`.


## Install

```
cd nrl

bash install.sh
```

Run it as your normal user, not with `sudo`; it asks for your password when it needs to install packages. Building eww takes a few minutes the first time. If you already have eww on your `PATH`, the build is skipped.

| Option | Effect |
| - | - |
| `--no-deps` | Skip apt (install the packages yourself) |
| `--no-eww` | Don't build eww; use the one already on your `PATH` |
| `EWW_REF=v0.6.0 ./install.sh` | Build a specific eww version (default: latest `master`) |


The installer creates:

```
~/.config/nrl/
├── nrl.conf          your settings (kept when you reinstall)
├── eww.yuck          panel layout
├── eww.scss          theme
└── scripts/
    ├── lib.sh        shared settings and file listing
    ├── feed.sh       folder watcher
    └── action.sh     click actions
~/.local/bin/nrl      launcher
~/.local/bin/eww      eww (if it was built)
~/Pictures/NRL/       watched screenshot folder
```

If `~/.local/bin` isn't on your `PATH`, the installer tells you how to add it. Reinstalling backs up the existing `~/.config/nrl` to `~/.config/nrl.bak-<date>` first.

Test it with:

```
nrl open
```


## Settings (`~/.config/nrl/nrl.conf`)

| Setting | Default | Meaning |
| - | - | - |
| `SCREENSHOT_DIR` | `$HOME/Pictures/NRL` | Folder NRL watches |
| `SHOW` | `5` | Thumbnails shown in the panel |
| `KEEP` | `0` | Newest images kept on disk; older ones are **permanently deleted**. `0` turns this off |
| `PURGE_MODE` | `trash` | `trash` (recoverable) or `delete` (permanent) |
| `MONITOR` | `0` | Monitor name from `xrandr --listmonitors` (e.g. `DP-1`, `eDP`) or an index |


After changing settings, run `nrl restart`.

> **Use a folder that holds only screenshots.** `KEEP` and PURGE act on every PNG/JPEG directly inside `SCREENSHOT_DIR`. As a safety net, NRL refuses to prune or purge if the folder is your home folder or the top level of `~/Pictures`, `~/Desktop`, `~/Downloads` or `~/Documents`.


## Link your screenshot tool

NRL doesn't take screenshots. It shows whatever lands in `SCREENSHOT_DIR`, so you have two ways to connect a tool:

- **Point the tool at NRL's folder** (`~/Pictures/NRL`). This is the recommended way and works with every tool below.

- **Point NRL at the tool's folder** by setting `SCREENSHOT_DIR` in `nrl.conf` to wherever your tool already saves. That folder should be screenshot-only (see the warning above).

The important part is that the tool **saves a file**. Copying to the clipboard alone doesn't create anything for NRL to show.

| Tool | How to make it save into `~/Pictures/NRL` |
| - | :-: |
| **Flameshot** | Run `flameshot gui --clipboard --path ~/Pictures/NRL` from your keybind, then press Enter to save and copy. To make Ctrl+C save as well, add `savePath=/home/YOU/Pictures/NRL`, `savePathFixed=true` and `saveAfterCopy=true` under `[General]` in `~/.config/flameshot/flameshot.ini`. |
| **maim** | `maim -s ~/Pictures/NRL/$(date +%F_%H-%M-%S).png` (region). Add `&& xclip -selection clipboard -t image/png -i "$_"` to copy too, or simply click the thumbnail in NRL. |
| **scrot** | `scrot -s ~/Pictures/NRL/%Y-%m-%d_%H-%M-%S.png` (region), or without `-s` for the full screen. |
| **Spectacle** (KDE) | Settings → Save → set **Default save location** to `~/Pictures/NRL` and enable autosave; or bind `spectacle -r -b -n -o ~/Pictures/NRL/shot-$(date +%s).png`. |
| **Ksnip** | Settings → Application → Saver: set the location to `~/Pictures/NRL` and enable **Automatically save new captures**. |
| **xfce4-screenshooter** | `xfce4-screenshooter -r -s ~/Pictures/NRL` (region). |
| **GNOME Screenshot** (X11) | `gnome-screenshot -a -f ~/Pictures/NRL/$(date +%F_%H-%M-%S).png` |
| **Anything else** | Look for a "save location", "output directory" or "autosave" option, or a command-line flag for the output file. |


The commands with `$(date ...)` need a shell. In i3, wrap them like this: `exec --no-startup-id sh -c 'maim -s ~/Pictures/NRL/$(date +%F_%H-%M-%S).png'`.


## Keybinds and autostart

The launcher's full path is `~/.local/bin/nrl`. Use the full path in keybinds, since many window managers don't load your shell's `PATH`.

| Command | Use it for |
| - | - |
| `nrl toggle` | A keybind to show/hide the panel |
| `nrl open` | Autostart at login |


**i3** (`~/.config/i3/config`):

```
exec --no-startup-id ~/.local/bin/nrl open
bindsym $mod+Shift+s exec --no-startup-id ~/.local/bin/nrl toggle
```

Reload i3 with `$mod+Shift+r`. If `$mod+Shift+s` is taken, pick another key.

**bspwm / sxhkd** (`~/.config/sxhkd/sxhkdrc`):

```
super + shift + s
    ~/.local/bin/nrl toggle
```

Add `~/.local/bin/nrl open &` to `~/.config/bspwm/bspwmrc` for autostart.

**Openbox** (`~/.config/openbox/rc.xml`, inside `<keyboard>`):

```
<keybind key="W-S-s">
  <action name="Execute"><command>~/.local/bin/nrl toggle</command></action>
</keybind>
```

Add `~/.local/bin/nrl open &` to `~/.config/openbox/autostart`.

**XFCE, KDE, Cinnamon, MATE, GNOME on X11:** add a custom shortcut in the keyboard settings with the command `/home/YOU/.local/bin/nrl toggle`. For autostart, create `~/.config/autostart/nrl.desktop`:

```
[Desktop Entry]
Type=Application
Name=NRL
Exec=/home/YOU/.local/bin/nrl open
X-GNOME-Autostart-Delay=2
```

Replace `YOU` with your username. Tiling window managers like i3 usually don't read `~/.config/autostart`, so use their own config there.

If the panel starts before your compositor and comes up without transparency, delay it, e.g. in i3: `exec --no-startup-id sh -c 'sleep 2; ~/.local/bin/nrl open'`.


## Position, monitors and the compositor

**Position.** The panel sits 10px from the left and 10px above the bottom of the screen. To move it, edit the `geometry` line in `~/.config/nrl/eww.yuck`, then run `nrl reload`:

```
:geometry (geometry :x "10px" :y "-10px" :anchor "bottom left")
```

`anchor` can be `top left`, `top right`, `bottom left`, `bottom right`, `center` and so on. To line it up with your notifications, use the same numbers as dunst's `offset` (`grep offset ~/.config/dunst/dunstrc`).

**Monitors.** Set `MONITOR` in `nrl.conf` to a name from `xrandr --listmonitors`. If that monitor isn't connected, the panel won't open; switch `MONITOR` back to `0` when you're undocked.

**Transparency and blur.** The background is 92% opaque by default (`$bg` in `eww.scss`). Transparency needs a compositor like picom. eww windows are "dock" type with the window class `Eww`, so if picom's `blur-background-exclude` contains `"window_type = 'dock'"`, NRL won't be blurred. To blur NRL without affecting other docks, change that line to:

```
"window_type = 'dock' && class_g != 'Eww'",
```

Then restart picom with `pkill picom; sleep 1; picom -b`. The `sleep` matters: without it, the new picom can start before the old one exits and quit immediately.


## Theming

`~/.config/nrl/eww.scss` starts with a block of color variables (a neutral dark theme). Change them and run `nrl reload`. The fonts, sizes and borders are below the variables.

To change the thumbnail size, edit `:image-width 128 :image-height 72` in `eww.yuck` and the matching `.thumb` sizes in `eww.scss`.


## Using it

| Action | Result |
| - | - |
| Left-click a thumbnail | Copies it to the clipboard |
| Right-click a thumbnail | Opens it in your image viewer |
| Hover a thumbnail | Shows the file name |
| PURGE | Clears the folder (trash or delete, per `PURGE_MODE`) |


| Command | Does |
| - | - |
| `nrl` / `nrl toggle` | Show or hide the panel |
| `nrl open` / `nrl close` | Show / hide |
| `nrl reload` | Apply edits to `eww.yuck` or `eww.scss` |
| `nrl restart` | Apply edits to `nrl.conf` |
| `nrl purge` | Same as the PURGE button |
| `nrl dir` | Print the watched folder |
| `nrl logs` | Follow eww's log for errors |



## Troubleshooting

| Problem | Fix |
| - | - |
| A screenshot doesn't appear | Check it saved a file: `ls -lt "$(nrl dir)"`. Copy-only captures don't create files. |
| The file is there but the panel is empty | Run `nrl restart`, then `nrl logs` to see errors. |
| An edit doesn't take effect | `nrl restart` restarts everything from scratch. |
| The panel opens on the wrong screen | Set `MONITOR` in `nrl.conf` to the right name from `xrandr --listmonitors`. |
| `nrl: command not found` | Add `~/.local/bin` to your `PATH`, or use the full path. |
| The eww build fails | Make sure all the build libraries in the bill of materials are installed, then run `./install.sh` again. |
| PURGE does nothing | Check `nrl logs`. NRL refuses to purge unsafe folders like `~` or `~/Pictures`. |



## Uninstall

```
bash uninstall.sh
```

This stops NRL, removes the `nrl` launcher, and asks before deleting `~/.config/nrl`. It leaves eww, system packages, your screenshots and any keybind/autostart lines you added in place.

