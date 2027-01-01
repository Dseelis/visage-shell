# Installing Visage Shell

Supported installer combinations: CachyOS and Niri. Run from the current working
directory as a regular user:

```sh
./install.sh
```

If Go is not installed, the installer script will prompt you to install it via pacman.
The installer will request sudo privileges for missing system packages and the selected
SDDM configuration. The shell, setup wizard, and user files are installed on your behalf.

| Profile | Contents |
| --- | --- |
| Recommended | Visage, Niri, and integration of audio, Wi-Fi, clipboard, and lock screen |
| Full | Recommended, Bluetooth, additional icons, Pixel Sakura, and a selection of native wallpapers |
| Custom | Required shell and add-ons selected from the list |

```sh
./install.sh --profile recommended --dry-run
./install.sh --profile custom --components desktop,bluetooth
./install.sh --profile full --skip-sddm
```

`--keep-niri` preserves the existing `config.kdl` byte-for-byte. If it does not contain
Visage autostart or loadable files, set them up according to
the [setup guide](SETUP.md). Without this flag, the installer supplements
the existing configuration. The build passes `niri validate`.

The installer builds the native night light widget. QML is compiled by Quickshell
from source code; Python and key QML entry points are verified during
release preparation. The profile with native wallpaper selection additionally builds a plugin
from the files included in the source code.

## Update

Run `./install.sh` from the new version of the working copy. The prepared release
will be placed in `${X
