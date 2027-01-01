"""Extract a standalone door from the master without changing the master."""
import bpy
from pathlib import Path
root = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root / 'SectorTwo.blend'))
for obj in list(bpy.data.objects):
    if not any(c.name in {'Frame', 'Shutter'} for c in obj.users_collection):
        bpy.data.objects.remove(obj, do_unlink=True)
    else:
        obj.location.x -= 45
for col in list(bpy.data.collections):
    if col.name not in {'Frame', 'Shutter', 'ASSET'}:
        bpy.data.collections.remove(col)
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        region = area.spaces.active.region_3d
        region.view_location = (0, 3, 8)
        region.view_distance = 28
        from mathutils import Euler
        region.view_rotation = Euler((1.42, 0, 0.32)).to_quaternion()
        area.spaces.active.shading.color_type = 'MATERIAL'
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(root / 'Garage.blend'), compress=True)
bpy.ops.export_scene.gltf(filepath=str(root / 'Garage.glb'), export_apply=True, export_animations=False)