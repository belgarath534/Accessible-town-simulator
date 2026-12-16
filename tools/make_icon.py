"""Draws the app icon: a little town on a round world under a night sky with a moon."""
from PIL import Image, ImageDraw
import os, random
S = 1024
img = Image.new("RGB", (S, S))
d = ImageDraw.Draw(img)
for y in range(S):  # sky
    t = y / S
    d.line([(0, y), (S, y)], fill=(int(20 + 40*t), int(24 + 60*t), int(70 + 90*t)))
random.seed(3)
for _ in range(70):
    x, y, r = random.randint(0, S), random.randint(0, 520), random.choice([2, 3, 4])
    d.ellipse([x-r, y-r, x+r, y+r], fill=(255, 250, 220))
d.ellipse([700, 120, 880, 300], fill=(255, 236, 170))          # moon
d.ellipse([750, 100, 920, 270], fill=(27, 35, 85))             # crescent bite
d.ellipse([-300, 560, S+300, 1700], fill=(70, 150, 80))        # round little world
d.ellipse([-260, 600, S+260, 1700], fill=(88, 176, 92))
def house(x, base, w, h, wall, roof):
    d.rectangle([x, base-h, x+w, base], fill=wall)
    d.polygon([(x-18, base-h), (x+w/2, base-h-w*0.6), (x+w+18, base-h)], fill=roof)
    d.rectangle([x+w*0.38, base-h*0.45, x+w*0.62, base], fill=(90, 60, 40))
    d.rectangle([x+w*0.12, base-h*0.8, x+w*0.32, base-h*0.58], fill=(255, 220, 120))
    d.rectangle([x+w*0.68, base-h*0.8, x+w*0.88, base-h*0.58], fill=(255, 220, 120))
house(170, 760, 190, 160, (240, 226, 200), (200, 70, 60))
house(430, 700, 220, 210, (236, 236, 244), (70, 110, 200))
house(710, 770, 170, 140, (250, 214, 160), (150, 80, 160))
d.rectangle([100, 820, 924, 850], fill=(200, 180, 130))      # road
out = os.path.join(os.path.dirname(__file__), "..", "TownSimulator", "Resources", "Assets.xcassets", "AppIcon.appiconset", "icon-1024.png")
img.save(out); print("wrote", out)
