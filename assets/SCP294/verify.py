import bpy,json
from mathutils import Vector
from pathlib import Path
root=Path(__file__).parent
def snapshot():
    result={}
    for o in bpy.data.objects:
        if o.type!='MESH':continue
        vs=[o.matrix_world@v.co for v in o.data.vertices]
        assert o.data.uv_layers.active
        result[o.name]=dict(triangles=sum(len(f.vertices)-2 for f in o.data.polygons),
            bounds=[e(v[i] for v in vs) for i in range(3) for e in (min,max)])
    return result
source=snapshot()
for name in ['CupXP','CupLuck','CupIncome','SCP294']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root/(name+'.glb')))
    data=snapshot()
    assert set(data)==(set(source) if name=='SCP294' else {name})
    for key,v in data.items():
        assert v['triangles']==source[key]['triangles']
        assert max(abs(a-b) for a,b in zip(v['bounds'],source[key]['bounds']))<.0001
(root/'roundtrip.json').write_text(json.dumps(dict(passed=True,meshes=source),indent=2))
