# Ryoku components in Amaterasu

The files in this directory incorporate source from the supplied Ryoku checkout
(see the bundled LICENSE and NOTICE). The original backdrop and shaders,
widget slot, clock faces, calendar, stats, note, shape and day progress views
run inside the existing Visage per-output wallpaper layer. The adapters connect
the same components to Visage's theme, setting store and system metrics.

Amaterasu uses the installed Ryogami package when present. The local build
from `tools/build-ryogami-picker.py` uses the upstream Qt interface, GPU card
renderer, shaders and keymap, with a private child pipe to
`tools/ryogami-local.py` for the Visage-compatible wallpaper endpoints.
The local build supports still images with color filtering, monitor and workspace
assignments, preview, favourites and picker settings. The Workshop tab plays
Wallpaper Engine video projects downloaded by Steam. It finds standard and
additional Steam libraries automatically. For a custom location, set
`paths.steamWorkshop` to the folder containing the Workshop item directories
(`steamapps/workshop/content/431960`). Live scenes, online sources and automatic
rotation require the upstream runtime. The local build keeps
the Qt default GPU selection. Visage uses its existing gallery when neither
picker is present.

The Stage Editor's viewport and drawer geometry, widget outlines and drag
gestures are adapted under `stage/`. The editor draws and edits the live
desktop with Visage's per-monitor settings store. Ryoku's depth effects,
framing service and plugin widget catalogues require the upstream runtime.
