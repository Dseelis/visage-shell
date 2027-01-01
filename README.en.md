# Visage Shell

[Русский](README.md) | **English**

![Visage theme illustration — red sun over mountains and torii gates](assets/visage.webp)

**v1.2 Uriel** · A desktop shell for Niri built with Quickshell and Qt Quick.

Pick wallpapers per monitor, match the accent color to their palette, and arrange widgets directly on the desktop. The sliders button on the bar opens the control center.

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

## Installing on CachyOS

From the checkout, run the installer as your desktop user:

```sh
./install.sh
```

The Go installer offers **Recommended**, **Full**, and **Custom** profiles. It
checks packages, builds Visage from source, validates the Niri configuration,
and backs up files before replacing them. **Full** includes the Pixel Sakura
SDDM theme and a source build of the optional native wallpaper picker. Preview
the plan with `./install.sh --profile recommended --dry-run`.
See the [installation guide](docs/INSTALL.md).

## Running and First Setup

Log into Niri. Visage starts from the compositor configuration, then opens a
separate fullscreen wizard on the first run. To revisit it, choose
**About → Run setup again** or run `~/.local/bin/visage-setup` in Niri.

For development from a checkout use `qs -p "$PWD"`. See the
[setup guide](docs/SETUP.md) for key bindings and system integration.

User settings are stored in `~/.config/my-de/settings.d/`. In **Updates**, you can check releases for the private `Dseelis/visage-shell` repository.

[Project specification](docs/SPECIFICATION.md) · [Architecture](docs/ARCHITECTURE.md)
