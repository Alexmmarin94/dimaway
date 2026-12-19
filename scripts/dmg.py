"""Create the Finder window and verify its saved layout after mounting."""
import json
import plistlib
from pathlib import Path
import sys

from ds_store import DSStore
from mac_alias import Alias

layout = json.loads(Path(".build/layout.json").read_text())
positions = {name: tuple(point) for name, point in layout["positions"].items()}
link = Path(".build") / layout["link"]
window = ((220, 100), (layout["width"], layout["height"]))
icon_size = 100
# Keep each release on its own volume. Old images share the Finder alias
# /Volumes/DimAway/.background.tiff, even when the background sizes differ.
version = plistlib.loads(Path("Resources/Info.plist").read_bytes())["CFBundleShortVersionString"]
volume = f"DimAway {version}"
background = Path(".build/Installer.tif")


def build():
    from dmgbuild import build_dmg

    build_dmg(".build/DimAway.dmg", volume, settings={
        "format": "UDZO",
        "files": [".build/DimAway.app", str(link)],
        "symlinks": {"Applications": "/Applications"},
        "background": str(background),
        "default_view": "icon-view",
        "window_rect": window,
        "icon_locations": positions,
        "icon_size": icon_size,
        "text_size": 14,
        "show_toolbar": False,
        "show_sidebar": False,
        "show_status_bar": False,
        "arrange_by": None,
    })


def verify(mount):
    with DSStore.open(str(mount / ".DS_Store"), "r") as store:
        bounds = store["."]["bwsp"]
        icons = store["."]["icvp"]
        assert store["."]["icvl"] == (b"type", b"icnv")
        assert bounds["WindowBounds"] == str(window).replace("(", "{").replace(")", "}")
        assert not any(bounds[k] for k in ("ShowToolbar", "ShowSidebar", "ShowStatusBar"))
        assert icons["arrangeBy"] == "none" and icons["iconSize"] == icon_size
        assert icons["backgroundType"] == 2 and icons["backgroundImageAlias"]
        alias = Alias.from_bytes(icons["backgroundImageAlias"])
        assert alias.volume.name == volume
        assert alias.volume.posix_path == f"/Volumes/{volume}"
        assert alias.target.posix_path == "/.background.tif"
        assert alias.target.filename == ".background.tif"
        print(f"Verified Finder background alias on {volume} at {alias.target.posix_path}")
        for item, point in positions.items():
            assert store[item]["Iloc"] == point
    assert (mount / ".background.tif").read_bytes() == background.read_bytes()
    shortcut = mount / "Privacy.inetloc"
    assert not shortcut.is_symlink() and shortcut.read_bytes() == link.read_bytes()
    assert not shortcut.stat().st_mode & 0o111
    print("Verified Finder layout, Retina background and non-executable Privacy link.")


if __name__ == "__main__":
    if len(sys.argv) == 1:
        build()
    else:
        verify(Path(sys.argv[1]))
