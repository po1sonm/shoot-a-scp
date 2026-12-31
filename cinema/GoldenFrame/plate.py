"""Extract only our static studio set and positive from the existing SilverPrint take."""
import bpy,sys
from pathlib import Path
out=Path(__file__).parent.resolve()
bpy.ops.wm.open_mainfile(filepath=str(Path(sys.argv[-1]).resolve()),load_ui=False)
s=bpy.context.scene
s.frame_set(420)
s.camera=None
s.timeline_markers.clear()
if s.sequence_editor:s.sequence_editor_clear()
for c in list(bpy.data.collections):
    if not c.name.startswith(('SET  ','PRINT  ')):
        for o in list(c.objects):
            bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.collections.remove(c)
for o in bpy.data.objects:
    o.animation_data_clear()
    if o.type=='LIGHT':o.data.animation_data_clear()
for m in list(bpy.data.materials)+[s.world]:
    if m.use_nodes:m.node_tree.animation_data_clear()
for o in bpy.data.objects:
    if o.type=='FONT' and 'S I L V E R' in o.data.body:o.data.body='A U    /    0 5'
for a in bpy.data.actions:a.use_fake_user=False
for _ in range(3):bpy.ops.outliner.orphans_purge(do_recursive=True)
s.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Valley.blend'),compress=True)
