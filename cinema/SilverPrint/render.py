import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from proof import *
quick='--final' not in sys.argv
bpy.ops.wm.open_mainfile(filepath=str(W/('Block.blend' if '--block' in sys.argv else ('Trimmed.blend' if '--trim' in sys.argv else 'SilverPrint.blend'))),load_ui=False)
s=bpy.context.scene
config(s,12);s.render.image_settings.color_mode='RGB'
s.render.resolution_x,s.render.resolution_y=(512,288) if quick else (1280,720)
s.render.use_motion_blur='--mb' in sys.argv
s.cycles.samples=3 if quick else (7 if '--quick' in sys.argv else 10)
s.cycles.use_denoising=True
s.cycles.preview_denoiser='OPTIX'
s.render.use_persistent_data=True
s.render.use_sequencer=False
if '--all' in sys.argv:frames=range(int(sys.argv[-2]),int(sys.argv[-1]))
else:frames=[int(x) for x in sys.argv[1:] if x.isnumeric()]
for j in frames:
 t=time.time();s.frame_set(j)
 p=W/('proofs' if quick else ('retake' if '--trim' in sys.argv else 'renders'))/('%04d.png'%j)
 s.render.filepath=str(p)
 bpy.ops.render.render(write_still=True)
 print('done',j,round(time.time()-t,3))
