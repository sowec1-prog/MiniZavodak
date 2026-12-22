from pathlib import Path
from PIL import Image,ImageStat
ROOT=Path(__file__).resolve().parents[1]
for name in ['kitchen_counter.png','kitchen_floor.png']:
 p=ROOT/'assets/backgrounds'/name
 assert p.exists(),f'missing dedicated kitchen material: {name}'
 with Image.open(p) as im:
  assert im.size==(1024,1024),f'{name}: 1024px material required'
  assert min(ImageStat.Stat(im.convert('RGB')).stddev)>4,f'{name}: surface must have real material variation'
print('PASS: dedicated 1024px stone counter and tiled floor materials')
