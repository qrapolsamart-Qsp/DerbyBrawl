"""Store the large painted pictures as high-quality lossy WebP in the build (the sprites stay lossless).

usage: python3 -I tools/set_lossy_imports.py   (run after adding large pictures, then import again)
Keeps the Android file under GitHub's 100 MiB limit.
"""
import glob
import os
import re

BIG = 90_000  # bytes; smaller PNGs are sprites
n = 0
for f in glob.glob("godot/assets/**/*.import", recursive=True):
    src = f[:-7]
    if not os.path.exists(src) or not (src.endswith(".jpg") or src.endswith(".png") and os.path.getsize(src) > BIG and "/kits/" + src.split("/")[-2] + "/art" not in src):
        continue
    s = open(f).read()
    t = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.9", re.sub(r"compress/mode=\d", "compress/mode=1", s))
    if t != s:
        open(f, "w").write(t)
        n += 1
print(n, "pictures set to lossy")
