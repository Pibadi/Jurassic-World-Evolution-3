"""Картинки для страницы на GitHub и руководства Steam: баннер, плашка с цифрами, квадратный логотип, скриншоты.

make_images.py <папка_со_скриншотами> <куда_класть>
Фон — шапка установщика (pkg/scripts/header.jpg), нарисованная кодом.
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SHOTS, OUT = Path(sys.argv[1]), Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
FONT = "C:/Windows/Fonts/segoeui.ttf"
BOLD = "C:/Windows/Fonts/segoeuib.ttf"
AMBER, LIGHT, DIM, DARK = (242, 178, 60), (226, 232, 220), (160, 176, 160), (14, 22, 17)
head = Image.open(ROOT / "pkg/scripts/header.jpg").convert("RGB")


def f(size, bold=False):
    return ImageFont.truetype(BOLD if bold else FONT, size)


def bg(w, h):
    """Фон джунглей нужного размера: шапка, растянутая с сохранением пропорций и обрезанная."""
    k = max(w / head.width, h / head.height)
    im = head.resize((int(head.width * k) + 1, int(head.height * k) + 1), Image.LANCZOS)
    x = (im.width - w) // 2
    return im.crop((x, 0, x + w, h))


# 1. Баннер
b = bg(1600, 420)
d = ImageDraw.Draw(b)
d.text((70, 120), "Jurassic World Evolution 3", font=f(40), fill=LIGHT)
d.text((66, 170), "Русский перевод", font=f(92, True), fill=AMBER)
d.text((72, 300), "Весь текст игры и всех дополнений · установщик в один клик", font=f(32), fill=LIGHT)
b.save(OUT / "banner.jpg", quality=92)

# 2. Плашка с цифрами
w, h = 1600, 300
c = Image.new("RGB", (w, h), DARK)
d = ImageDraw.Draw(c)
items = [("40 000", "строк текста"), ("5", "дополнений"), ("2 000", "биографий учёных"), ("3 900", "реплик в субтитрах")]
cw = w // len(items)
for i, (num, cap) in enumerate(items):
    x = i * cw
    d.rounded_rectangle((x + 20, 30, x + cw - 20, h - 30), 18, fill=(28, 42, 33), outline=(60, 84, 64), width=2)
    tw = d.textlength(num, font=f(84, True)); d.text((x + (cw - tw) / 2, 62), num, font=f(84, True), fill=AMBER)
    tw = d.textlength(cap, font=f(30)); d.text((x + (cw - tw) / 2, 186), cap, font=f(30), fill=LIGHT)
c.save(OUT / "numbers.png")

# 3. Квадратный логотип для руководства Steam
s = bg(1400, 700).crop((700, 0, 1400, 700)).resize((512, 512), Image.LANCZOS)
d = ImageDraw.Draw(s)
d.rounded_rectangle((0, 0, 511, 511), 0, outline=AMBER, width=8)
for txt, size, y, col in (("JWE3", 120, 120, LIGHT), ("РУС", 150, 245, AMBER)):
    tw = d.textlength(txt, font=f(size, True)); d.text(((512 - tw) / 2, y), txt, font=f(size, True), fill=col)
s.save(OUT / "steam-logo.png")

# 4. Скриншоты: имя файла -> имя на странице
for src, name in (("2.webp", "menu"), ("3.webp", "settings-gameplay"), ("5.webp", "settings-graphics"),
                  ("6.webp", "settings-sound"), ("7.webp", "settings-gamepad"), ("9.webp", "settings-accessibility")):
    p = SHOTS / src
    if not p.exists():
        continue
    im = Image.open(p).convert("RGB")
    if im.width > 1600:
        im = im.resize((1600, int(im.height * 1600 / im.width)), Image.LANCZOS)
    im.save(OUT / f"{name}.jpg", quality=88)
print("ok", sorted(x.name for x in OUT.iterdir()))
