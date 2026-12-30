"""Use adjacent stereo master for the Git copy. The full local blend can also be packed."""
from pathlib import Path
import sys, os
sys.path.insert(0,str(Path(__file__).parent))
from proof import *
bpy.ops.wm.open_mainfile(filepath=str(W/'Trimmed.blend'),load_ui=False)
s=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
# Make sure the client can scrub outside our working directory without a cached drive path.
sound=s.sequence_editor.sequences_all[0].sound
if not sound.packed_file:raise ValueError('No audio on edit')
print('master',sound.packed_file.size)
for image in bpy.data.images:
 if image.source=='FILE' and not image.packed_file:raise ValueError(image.name)
s.render.filepath='//rushes/exposure_'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'Review/SilverPrint.blend'),compress=True,relative_remap=False)
sound.filepath=str(D/'SilverPrint.wav')
if sound.packed_file:sound.unpack(method='USE_ORIGINAL')
sound.filepath='//SilverPrint.wav'
bpy.ops.wm.save_as_mainfile(filepath=str(D/'SilverPrint.blend'),compress=True,relative_remap=False)
bpy.ops.wm.open_mainfile(filepath=str(D/'SilverPrint.blend'),load_ui=False)
sc=bpy.context.scene
q=sc.sequence_editor.sequences_all[0].sound
print('audio',q.filepath,Path(bpy.path.abspath(q.filepath)).is_file())
assert Path(bpy.path.abspath(q.filepath)).is_file()
assert sc.render.fps==30 and sc.render.fps_base==1 and sc.sequence_editor.sequences_all[0].frame_final_duration==844
print('end',sc.frame_end,sc.render.fps,len(sc.objects))
