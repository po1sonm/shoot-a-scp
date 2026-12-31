"""Store the baked camera, materials, set and a relative sync track for review."""
from pathlib import Path
import bpy,os
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("GOLD_LAB",D.parents[2]/"GoldenLab"))
bpy.ops.wm.open_mainfile(filepath=str(W/'Goldstrike.blend'),load_ui=False)
s=bpy.context.scene
s.frame_set(124)
seq=s.sequence_editor_create()
audio=seq.sequences.new_sound("Goldstrike",str(D/'Goldstrike.wav'),1,0)
audio.sound.filepath="//Goldstrike.wav"
s.sync_mode='AUDIO_SYNC'
s.render.filepath="//frames/"
s.render.use_sequencer=False
bpy.ops.outliner.orphans_purge(do_recursive=True)
for im in bpy.data.images:
    if im.packed_file:im.filepath="//"+im.name
for c in list(bpy.data.collections):
    if not c.objects and not c.children:bpy.data.collections.remove(c)
bpy.ops.outliner.orphans_purge(do_recursive=True)
target=D/'Goldstrike.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True,relative_remap=False)
bpy.ops.wm.open_mainfile(filepath=str(target),load_ui=False)
s=bpy.context.scene
assert s.sequence_editor.sequences['Goldstrike'].frame_start==0
assert Path(bpy.path.abspath(s.sequence_editor.sequences['Goldstrike'].sound.filepath)).is_file()
assert s.camera and len(s.objects)>600 and not bpy.data.texts
print('Packaged',s.name,len(s.objects),'objects with relative audio')
