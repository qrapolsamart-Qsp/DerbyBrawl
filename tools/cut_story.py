"""Story paintings (art/story, 1344x756) -> godot/assets/story at 1920x1080, the size most screens show them at.

usage: python3 -I tools/cut_story.py
"""
import glob
import os

from PIL import Image

for f in sorted(glob.glob("art/story/*.jpg")):
    Image.open(f).convert("RGB").resize((1920, 1080), Image.LANCZOS).save("godot/assets/story/" + os.path.basename(f), quality=90)
    print(f)
