"""خروجی make_posters.cjs را برای بازی کوچک می‌کند: python3 pack.py <پوشه‌ی خروجی>. رنگ زمینه‌ی پایین هر پوستر را چاپ می‌کند."""
import glob, os, sys
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "../../assets/art/occasion")
os.makedirs(OUT, exist_ok=True)
for p in sorted(glob.glob(sys.argv[1] + "/*_back.png")):
    key = os.path.basename(p)[:-9]
    back, front = (Image.open(p.replace("_back", s)).convert("RGBA").crop((0, 0, 900, 1440)).resize((720, 1152), Image.LANCZOS) for s in ("_back", "_front"))
    base = back.copy()
    base.alpha_composite(front)
    r, g, b, _ = base.getpixel((360, 1150))
    back.convert("RGB").save(f"{OUT}/{key}_back.webp", quality=80, method=6)
    front.save(f"{OUT}/{key}_front.webp", quality=84, method=6)
    Image.open(p.replace("_back", "_token")).save(f"{OUT}/{key}_token.webp", quality=90, method=6)
    print(f"{key} #{r:02x}{g:02x}{b:02x}")
