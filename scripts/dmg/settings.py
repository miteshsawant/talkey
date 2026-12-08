# dmgbuild settings for the Talkey installer window.
# Usage: dmgbuild -s scripts/dmg/settings.py -D app=/path/Talkey.app -D background=/path/bg.tiff "Talkey" out.dmg
import os

app = defines["app"]  # noqa: F821 (provided by dmgbuild)
app_name = os.path.basename(app)

format = "ULFO"                 # LZFSE compressed, macOS 10.11+
filesystem = "APFS"
files = [app]
symlinks = {"Applications": "/Applications"}
# No hide_extensions: it writes com.apple.FinderInfo onto the bundle, which breaks
# `codesign --verify --strict` on the app. Finder hides ".app" by default anyway.

background = defines["background"]  # noqa: F821
window_rect = ((200, 200), (640, 400))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False

icon_size = 128
text_size = 13
# Keep in sync with make-background.py (APP_X, APPS_X, ICON_Y).
icon_locations = {
    app_name: (170, 190),
    "Applications": (470, 190),
}
