"""Extract a portable, unmodified copy of only SilverPrint's pickup rig and optical effects."""
import bpy,sys
from pathlib import Path
d=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(Path(sys.argv[1]).resolve()),load_ui=False)
take={c for c in bpy.data.collections if c.name.startswith(('LENS ','FX 01','FX 02','FX 03'))}
for c in take:
    for ob in list(c.objects):
        if ob.parent and ob.parent.name=='Negative':c.objects.unlink(ob)
bpy.data.libraries.write(str(d/'Reporter.blend'),take,fake_user=True,compress=True)
