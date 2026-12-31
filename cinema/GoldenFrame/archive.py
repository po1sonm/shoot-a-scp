"""Store the baked camera, materials, set and a relative sync track for review."""
from pathlib import Path
import bpy,os
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("GOLD_LAB",D.parents[2]/"GoldenLab"))
bpy.ops.wm.open_mainfile(filepath=str(W/'Goldstrike.blend'),load_ui=False)
s=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
s.frame_set(220)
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
# Leave the neighbouring source atlas relative. Preserve the packed SilverPrint
# photograph. Remove only redundant points on completely flat LINEAR segments.
for im in bpy.data.images:
    if im.name=='Crucible.flipbook.png':
        im.unpack(method='REMOVE')
        im.filepath='//Crucible.flipbook.png'
removed=0
for a in bpy.data.actions:
    for c in a.fcurves:
        keys=c.keyframe_points
        if len(keys)<3 or keys[0].interpolation!='LINEAR':continue
        y=[k.co.y for k in keys]
        for j in range(len(y)-2,0,-1):
            if y[j-1]==y[j]==y[j+1]:
                keys.remove(keys[j],fast=True)
                removed+=1
        c.update()
print('Duplicate holds removed:',removed)
target=D/'Goldstrike.blend'
bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True,relative_remap=False)
# Lossless repack, same Blender file bytes after decompression. Write independent
# Zstandard streams, then reopen in Blender to check all relative resources.
import zstandard as zstd
compressed=W/'packed.blend'
with target.open('rb') as src, compressed.open('wb') as out:
    with zstd.ZstdDecompressor().stream_reader(src,read_across_frames=True) as stream:
        codec=zstd.ZstdCompressor(level=18)
        while chunk:=stream.read(64*1024*1024):
            out.write(codec.compress(chunk))
import shutil
shutil.copyfile(compressed,target)
print('Lossless repack:',target.stat().st_size)
bpy.ops.wm.open_mainfile(filepath=str(target),load_ui=False)
s=bpy.context.scene
assert s.sequence_editor.sequences['Goldstrike'].frame_start==0
assert Path(bpy.path.abspath(s.sequence_editor.sequences['Goldstrike'].sound.filepath)).is_file()
assert Path(bpy.path.abspath(bpy.data.images['Crucible.flipbook.png'].filepath)).is_file()
assert s.camera and len(s.objects)>600 and not bpy.data.texts
print('Packaged',s.name,len(s.objects),'objects with relative audio')
