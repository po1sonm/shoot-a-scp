import bpy,sys,time,os
from pathlib import Path
D=Path(__file__).parent.resolve()
W=Path(os.environ.get("EXPOSURE_LAB",D.parents[2]/"ContinuityLab"))
bpy.ops.wm.open_mainfile(filepath=str(W/'Continuity.blend'),load_ui=False)
s=bpy.context.scene
s.render.engine='CYCLES'
cp=bpy.context.preferences.addons['cycles'].preferences
devices=cp.get_devices_for_type('OPTIX')
if '--cpu' not in sys.argv and any(d.type=='OPTIX' for d in devices):
    cp.compute_device_type='OPTIX'
    for dev in devices:dev.use=(dev.type=='OPTIX')
    s.cycles.device='GPU'
else:s.cycles.device='CPU'
quick='--small' in sys.argv
s.render.threads_mode='FIXED';s.render.threads=8
s.render.use_persistent_data=True;s.cycles.samples=4 if quick else 20
s.cycles.use_denoising=True;s.cycles.use_adaptive_sampling=False
s.cycles.max_bounces=2;s.cycles.diffuse_bounces=0;s.cycles.glossy_bounces=2;s.cycles.transparent_max_bounces=12
s.render.resolution_percentage=40 if quick else 75
s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGB';s.render.image_settings.compression=8
s.view_settings.view_transform='Khronos PBR Neutral'
s.render.use_motion_blur=False
s.render.use_file_extension=True;s.render.fps=30
print('device',s.cycles.device)
frames=range(int(sys.argv[-2]),int(sys.argv[-1])) if '--range' in sys.argv else [int(x) for x in sys.argv[1:] if x.isnumeric()]
folder=W/('proofs' if quick else 'renders');folder.mkdir(exist_ok=True)
for f in frames:
    s.cycles.samples=4 if quick else (8 if 710<=f<=763 else 5)
    if '--resume' in sys.argv and (folder/f'{f:03d}.png').is_file():continue
    t=time.time();s.frame_set(f)
    s.render.filepath=str(folder/f'{f:03d}.png')
    bpy.ops.render.render(write_still=True)
    print('done',f,round(time.time()-t,3))
