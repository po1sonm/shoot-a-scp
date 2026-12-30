"""Original paint, signage and displays for the Foundation camera kiosk."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent
atlas = Image.new("RGB", (2048, 1024), "#192833")
draw = ImageDraw.Draw(atlas)
fonts = Path("C:/Windows/Fonts")
font_bold = fonts / "segoeuib.ttf"
font_mono = fonts / "consola.ttf"
rng = Random(31)

palette = ["#263645", "#334656", "#526779", "#718897",
           "#152430", "#213842", "#29495a", "#101c25"]
for i, color in enumerate(palette):
    tile = Image.new("RGB", (256, 256), color)
    base = tile.getpixel((0, 0))
    tile.putdata([tuple(max(0, min(255, v + variation)) for v in base)
                  for variation in (rng.choice((-2, -1, 0, 0, 1, 2)) for _ in range(256**2))])
    atlas.paste(tile, (i*256, 0))

def text(x, y, value, size, color, mono=False, anchor="mm"):
    draw.text((x, y), value, fill=color, anchor=anchor,
              font=ImageFont.truetype(str(font_mono if mono else font_bold), size))

logo = Image.open(root/"textures"/"SCP_Insignia_Source.png").convert("RGBA").getchannel("A")
logo = logo.crop(logo.getbbox())

def emblem(cx, cy, radius, color):
    mask = logo.copy()
    mask.thumbnail((2*radius, 2*radius), Image.Resampling.LANCZOS)
    atlas.paste(color, (cx-mask.width//2, cy-mask.height//2,
                        cx-mask.width//2+mask.width, cy-mask.height//2+mask.height), mask)

draw.rectangle((0,272,1423,563),fill="#152431")
draw.rounded_rectangle((24,299,1399,540),radius=37,outline="#465e6a",width=4)
emblem(174,414,79,"#bdcbd3")
text(822,400,"КАМЕРЫ",160,"#101a22")
text(820,393,"КАМЕРЫ",160,"#d4e0e5")
text(820,502,"FOUNDATION PHOTO EQUIPMENT",37,"#a9c5ca",True)
draw.rounded_rectangle((292,489,360,500),radius=2,fill="#70e0da")
draw.rounded_rectangle((1289,489,1357,500),radius=2,fill="#70e0da")

draw.rectangle((1450,272,2031,822),fill="#263b49")
draw.rounded_rectangle((1480,301,2002,794),radius=57,outline="#587181",width=6)
emblem(1740,519,165,"#b6c8cf")
text(1740,733,"FOUNDATION  /  PHOTO DIV.",26,"#9cb6be",True)

draw.rectangle((0,591,703,1011),fill="#071e27")
draw.rounded_rectangle((17,607,685,995),radius=34,outline="#2f898a",width=4)
for y in range(629,978,12):
    draw.line((28,y,675,y),fill="#0b2c33",width=2)
emblem(353,765,88,"#85ded7")
text(351,915,"ТЕРМИНАЛ КАМЕР",40,"#9be5df",True)

draw.rectangle((734,592,1097,778),fill="#1b2b37")
draw.rounded_rectangle((754,613,1077,758),radius=13,outline="#506978",width=4)
text(915,658,"CAM-01",50,"#a3bbc4",True)
text(915,718,"SERVICE ACCESS",24,"#748f9a",True)

stripe=Image.new("RGB",(208,98),"#16242b")
stripe_draw=ImageDraw.Draw(stripe)
for x in range(-65,210,61):
    stripe_draw.polygon([(x,98),(x+25,98),(x+91,0),(x+66,0)],fill="#d2bb49")
atlas.paste(stripe,(1130,591))

draw.rectangle((734,803,1097,1011),fill="#16333e")
draw.rounded_rectangle((750,818,1081,995),radius=14,outline="#417278",width=5)
draw.line((779,951,1052,951),fill="#6abbbb",width=4)
text(915,895,"OPTICAL",34,"#82bfbe",True)

(root/"textures").mkdir(exist_ok=True)
atlas.save(root/"textures"/"CameraShop_Atlas.png",optimize=True)
