"""Create the Finder window and verify its saved layout after mounting."""
from pathlib import Path
import sys

from ds_store import DSStore

# Finder coordinates are in points from the top left. The arrow in Sky.svg
# is centred at (300, 150), halfway between the two icon centres.
positions = {"DimAway.app": (150, 150), "Applications": (450, 150)}
window = ((220, 150), (600, 360))
icon_size = 100
background = Path(".build/Sky.tiff")


def build():
    from dmgbuild import build_dmg

    build_dmg(".build/DimAway.dmg", "DimAway", settings={
        "format": "UDZO",
        "files": [".build/DimAway.app"],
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
        for item, point in positions.items():
            assert store[item]["Iloc"] == point
    assert (mount / ".background.tiff").read_bytes() == background.read_bytes()
    print("Verified the Finder window, both icon positions and Retina background.")


if __name__ == "__main__":
    if len(sys.argv) == 1:
        build()
    else:
        verify(Path(sys.argv[1]))
