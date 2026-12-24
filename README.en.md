# Visage Shell

[Русский](README.md) | **English**

![Amaterasu theme illustration — red sun over mountains and torii gates](assets/amaterasu.webp)

**Amaterasu 天照** · A desktop shell for Niri built with Quickshell and Qt Quick.

Pick wallpapers per monitor, match the accent color to their palette, and arrange widgets directly on the desktop. The **天照** button on the bar opens the control center.

## Desktop

| Where | What you can do |
| --- | --- |
| Wallpaper gallery | Open the gallery with **Mod+W**, preview wallpapers on your monitor, and press **Enter** to apply. Each workspace can have its own image. |
| Widget editor | Press **Mod+Shift+D**. The desktop zooms out and the widget catalog opens on the right. Drag a widget onto an open spot and pull a frame corner to resize it. |
| Bar and dock | Choose a bar shape in settings (including a downward curve), drag widgets between sections, and adjust the dock size and position. |
| Audio | Click the volume widget to adjust individual apps in the mixer. Sound settings also include a 10-band EasyEffects equalizer. |
| App launcher | Find apps even with the wrong keyboard layout (for example, searching Discord as `вшысщкв`). |
| Wellbeing | View today's screen time and per-app breakdown. History is kept for 30 days. |

## Visage Store

The store includes extensions, sound packs, and Fastfetch presets. Here you can toggle bar lyrics, the CPU Cat indicator, kanji workspace numerals, or **Winter Mode** (falling snow on the wallpaper layer, an optional low snowdrift at the bottom edge, and interactive snow on windows that you can brush off with the mouse), and choose notification sounds. Installed Fastfetch presets appear in settings, where you can pick a logo or set your own image.

<p align="center">
  <img src="assets/fastfetch/banana.jpeg" height="96" alt="Banana frame">
  <img src="assets/fastfetch/cover.png" height="96" alt="Pastel portrait">
  <img src="assets/fastfetch/needy-girl.webp" height="96" alt="Needy Girl illustration">
</p>
<p align="center"><em>Three images from the built-in Fastfetch collection</em></p>

## Installing dotfiles

From the project directory, run:

```sh
./install.sh
```

Requires Niri, Quickshell, and Python 3. When the system locale is Ukrainian, the installer and first-run Visage interface default to Ukrainian. The script connects Visage Shell and Visage Core, validates the Niri configuration, and backs up replaced files to `~/.local/state/visage-shell/backups/` or `$XDG_STATE_HOME/visage-shell/backups/`. If SDDM is installed, the script applies **Pixel Sakura** and prompts for administrator privileges. That theme requires SDDM with Qt 6 and Qt Multimedia with FFmpeg.

Use `--skip-sddm` to skip login screen configuration. Use `--keep-niri` to keep your current `config.kdl`. You can copy includes and keybindings from the [setup guide](docs/SETUP.md).

## Running

If the repository is located at `~/Projects/visage-shell`, launch the shell from a Niri session with:

```sh
qs -p "$HOME/Projects/visage-shell"
```

Keybindings are defined in your Niri config. See the [setup guide](docs/SETUP.md) for wiring them up, running the Visage Core service, and configuring system integration.

On the first run inside Niri, the setup wizard opens automatically. During the app installation step, you can pick the AngelOS profile, customize the list, and install available packages via pacman or Flatpak. To run it again, open **About → Run setup again** in settings.

User settings are stored in `~/.config/my-de/settings.d/`. In **Updates**, you can check releases for the private `Dseelis/visage-shell` repository.

[Project specification](docs/SPECIFICATION.md) · [Architecture](docs/ARCHITECTURE.md)
