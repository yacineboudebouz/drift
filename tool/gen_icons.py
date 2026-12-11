"""Generate Android launcher icons from the master PNGs in assets/branding/.

Manual equivalent of flutter_launcher_icons (whose runner is broken on
this machine): legacy density mipmaps, adaptive foreground mipmaps, the
anydpi-v26 adaptive xml pair, and the background color.
"""

import os

from PIL import Image

RES = "android/app/src/main/res"
DENSITIES = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
"""

BACKGROUND_XML = """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#1D4ED8</color>
</resources>
"""


def save_resized(source: str, dest: str, size: int) -> None:
    image = Image.open(source).convert("RGBA")
    image = image.resize((size, size), Image.LANCZOS)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    image.save(dest)
    print(dest)


def main() -> None:
    legacy = "assets/branding/drift_icon_1024.png"
    foreground = "assets/branding/drift_icon_foreground_1024.png"
    for density, size in DENSITIES.items():
        save_resized(legacy, f"{RES}/mipmap-{density}/ic_launcher.png", size)
        save_resized(
            foreground,
            f"{RES}/mipmap-{density}/ic_launcher_foreground.png",
            size,
        )

    anydpi = f"{RES}/mipmap-anydpi-v26"
    os.makedirs(anydpi, exist_ok=True)
    for name in ("ic_launcher.xml", "ic_launcher_round.xml"):
        with open(f"{anydpi}/{name}", "w", encoding="utf-8") as fh:
            fh.write(ADAPTIVE_XML)
        print(f"{anydpi}/{name}")

    values = f"{RES}/values"
    os.makedirs(values, exist_ok=True)
    with open(f"{values}/ic_launcher_background.xml", "w", encoding="utf-8") as fh:
        fh.write(BACKGROUND_XML)
    print(f"{values}/ic_launcher_background.xml")


if __name__ == "__main__":
    main()
