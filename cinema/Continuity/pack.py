"""Serialize only RGBA samples of the offline portraits. No external content URLs."""
from pathlib import Path
import numpy as np, base64, zstandard as z, os
from PIL import Image
D=Path(__file__).resolve().parent
W=Path(os.getenv('EXPOSURE_LAB',D.parents[2]/'ContinuityLab'))
for first,edition in [(1,'A'),(9,'B')]:
    lines=['-- Blender negatives. Regenerate via cinema/Continuity/pack.py','return {']
    for i in range(first,first+8):
        pixels=np.array(Image.open(W/f'plate{i:02}.png'))
        assert pixels.shape==(224,224,4)
        pixels[pixels[:,:,3]==0]=0
        pixels[:,:,:3]&=248
        raw=pixels.tobytes()
        coded=base64.b64encode(z.ZstdCompressor(level=14).compress(raw))
        assert z.ZstdDecompressor().decompress(base64.b64decode(coded))==raw
        lines.append('    [%d]="%s",'%(i,coded.decode('ascii')))
    lines.append('}\n')
    data='\n'.join(lines)
    assert len(data)<190000
    (D.parents[1]/'src'/('Negatives'+edition+'.luau')).write_bytes(data.encode())
    print(edition,len(data))
