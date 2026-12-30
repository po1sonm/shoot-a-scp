"""Build the original label and material atlas from the checked-out DailyConfig."""
import re
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
config = (HERE / '../../src/DailyConfig.luau').resolve().read_text(encoding='utf-8')
sectors = re.findall(r'\{name="([^"]+)",\s*weight=(\d+),\s*cash=([.\d]+),\s*xp=([.\d]+),\s*tint="([A-F0-9]+)"\}', config)
assert len(sectors) == 8

image = Image.new('RGB', (2048, 1024), '#131c24')
draw = ImageDraw.Draw(image)
font_path = Path('C:/Windows/Fonts')
def font(size, bold=False):
    return ImageFont.truetype(str(font_path / ('segoeuib.ttf' if bold else 'segoeui.ttf')), size)
def label(x, y, value, size, tint, bold=False, anchor='mm'):
    draw.text((x, y), value, font=font(size, bold), fill=tint, anchor=anchor)

def coin(x, y, accent):
    for cy in [y+20, y+5, y-10]:
        draw.ellipse((x-40, cy-16, x+40, cy+15), fill='#15282c', outline=accent, width=5)
    draw.line((x-16,y-10,x+16,y-10), fill=accent, width=5)

def xp(x, y, accent):
    pts = [(x,y-38),(x+34,y-12),(x+34,y+19),(x,y+40),(x-34,y+19),(x-34,y-12),(x,y-38)]
    draw.line(pts, fill=accent, width=5, joint='curve')
    label(x,y,'XP',29,accent,True)

def kit(x, y, accent):
    draw.rounded_rectangle((x-49,y-29,x+49,y+36), 7, fill='#192c34', outline=accent, width=5)
    draw.rectangle((x-14,y-42,x+14,y-29), outline=accent,width=4)
    draw.line((x-49,y-4,x+49,y-4), fill=accent, width=4)
    draw.line((x-17,y+14,x+17,y+14), fill=accent,width=4)
    draw.line((x,y-1,x,y+29), fill=accent,width=4)

for i,(name,weight,cash,experience,tint) in enumerate(sectors):
    x = i%4*256
    y = i//4*216
    accent = '#e5c874' if i == 7 else '#84dbd7'
    draw.rectangle((x,y,x+255,y+215), fill='#162832' if i%2 else '#1c3038')
    draw.rounded_rectangle((x+15,y+16,x+241,y+200), 18, outline='#486872', width=3)
    draw.line((x+34,y+37,x+84,y+37), fill=accent, width=4)
    label(x+212,y+39,f'{i+1:02}',21,'#b1c6c6',True)
    icon = kit if float(cash)>0 and float(experience)>0 else coin if float(cash)>0 else xp
    icon(x+128,y+100,accent)
    label(x+128,y+170,name.upper(),23,'#e3eeec',True)

draw.rectangle((0,448,1023,687), fill='#14252e')
draw.rectangle((18,466,1005,669), outline='#67828a', width=4)
draw.rectangle((41,494,51,643), fill='#51e4d1')
label(80,533,'КОЛЕСО АНОМАЛИЙ',69,'#e0eceb',True,'lm')
label(82,611,'FOUNDATION REWARD TERMINAL',38,'#91bdc0',True,'lm')
label(962,621,'RT–08',39,'#e5c874',True,'rm')

draw.rectangle((0,704,511,879), fill='#0b2429')
draw.rectangle((16,720,495,863), outline='#347e83', width=3)
draw.ellipse((46,775,78,807), fill='#76f5dc')
label(109,793,'НАГРАДЫ',65,'#acf4e7',True,'lm')

draw.rectangle((528,704,783,959), fill='#162931')
draw.ellipse((554,730,757,933), outline='#6b9c9f', width=5)
label(656,817,'RT-08',56,'#d7e9e9',True)
label(656,875,'SCP',32,'#7fe4cf',True)

hazard = Image.new('RGB', (224,128), '#1d272c')
hazard_draw = ImageDraw.Draw(hazard)
for offset in range(-72,254,38):
    hazard_draw.polygon([(offset,128),(offset+17,128),(offset+65,0),(offset+48,0)],fill='#d5a843')
image.paste(hazard,(800,704))
draw.rectangle((0,880,511,1023), fill='#17252e')
draw.rectangle((12,892,499,1011), outline='#435967', width=3)
label(256,941,'SERVICE ACCESS',38,'#a4b9bf',True)
label(256,982,'RT–08  /  FOUNDATION',19,'#769399',True)

palette = ['#222b34','#36434f','#555e68','#121923','#70828c','#293943','#b08c3c','#364d55']
for i,color in enumerate(palette):
    x = 1088+i%4*224
    y = 520+i//4*224
    draw.rectangle((x,y,x+189,y+189),fill=color)
(HERE/'textures').mkdir(exist_ok=True)
image.save(HERE/'textures/RewardWheel_Atlas.png', optimize=True)
