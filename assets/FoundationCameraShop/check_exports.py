"""Verify clean Blender re-imports of the FBX and GLB deliveries."""
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector

root=Path(__file__).resolve().parent
expected=json.loads((root/"validation.json").read_text(encoding="utf-8"))
formats=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["glb","fbx"]
report={}
for ext in formats:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    file=root/f"FoundationCameraShop.{ext}"
    if ext=="glb":
        bpy.ops.import_scene.gltf(filepath=str(file))
    elif ext=="fbx":
        bpy.ops.import_scene.fbx(filepath=str(file),use_image_search=False)
    else:
        raise ValueError(f"Unknown format: {ext}")
    meshes=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    assert {o.name for o in meshes}==set(expected["triangles"])
    assert "ReviewFloor" not in bpy.context.scene.objects
    baked=bpy.data.objects["FoundationCameraShop"]
    assert baked.type=="EMPTY" and baked.matrix_world.translation.length<1e-5
    verts=[]
    totals=0
    for o in meshes:
        mesh=o.data
        mesh.calc_loop_triangles()
        totals+=len(mesh.loop_triangles)
        verts.extend(o.matrix_world@v.co for v in mesh.vertices)
        uv=mesh.uv_layers.active
        assert uv is not None
        assert all(face.normal.length>.99 for face in mesh.polygons)
        assert all(0<=c<=1 for loop in uv.data for c in loop.uv)
    extents=[max(v[i] for v in verts)-min(v[i] for v in verts) for i in range(3)]
    assert all(abs(real-planned)<.03 for real,planned in zip(extents,expected["sizeStudsWidthDepthHeight"]))
    assert totals==expected["totalTriangles"]
    assert abs(min(v.z for v in verts))<.001
    textures=[image.name for image in bpy.data.images if tuple(image.size)==(2048,1024)]
    assert textures

    monitor=bpy.data.objects["Monitor"]
    screen=bpy.data.objects["MonitorScreen"]
    assert screen.parent==monitor and screen.type=="MESH"
    stable=bpy.data.objects["Counter"]
    stable_matrix=stable.matrix_world.copy()
    center=sum((v.co.copy() for v in screen.data.vertices),Vector())/len(screen.data.vertices)
    before=screen.matrix_world@center
    monitor.matrix_basis=monitor.matrix_basis @ Matrix.Rotation(math.radians(26),4,"Z")
    bpy.context.view_layer.update()
    assert ((screen.matrix_world@center)-before).length>.03
    assert stable.matrix_world==stable_matrix
    report[ext]={"meshes":len(meshes),"triangles":totals,"sizeStuds":extents,
                 "atlas":textures,"screenFollowsMonitor":True}
(root/"roundtrip.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
print(json.dumps(report))
