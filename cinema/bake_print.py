"""Bake the live Luau pose export onto camera-space layers. No Roblox required."""
import bpy as b
from math import sin, cos, radians, pi, exp
from mathutils import Vector as V, Matrix


def emitter():
    mat=b.data.materials.new('Developing film')
    mat.use_nodes=True
    tree=mat.node_tree
    def link(a,i,d,j):
        tree.links.new(a.outputs[i],d.inputs[j])
    color=tree.nodes.new('ShaderNodeVertexColor')
    color.layer_name='Pigment'
    light=tree.nodes.new('ShaderNodeEmission')
    clear=tree.nodes.new('ShaderNodeBsdfTransparent')
    mix=tree.nodes.new('ShaderNodeMixShader')
    link(color,0,light,0)
    link(color,1,mix,0)
    link(clear,0,mix,1)
    link(light,0,mix,2)
    link(mix,0,tree.nodes.get('Material Output'),0)
    return mat


def bake(g):
    globals().update({k:v for k,v in g.items() if not k.startswith('_')})
    for o in paper.children_recursive:
        o.hide_render=True
        o.hide_viewport=True
    material=emitter()
    source=packet['frames']
    # The outgoing paper is replaced only in the offline mock. Reuse Pixel.
    counters={}
    labels={}
    tabs=node('Meter',overlay)
    badge=node('Tier',overlay)
    info=node('Print legend',overlay)
    label(info,'Пиксель',-134,49,'101532',0)
    label(info,'Обычный',-176,28)
    label(info,'Luck ×10       $40/с',-372,47,'97FF55')
    stamp=node('Specimen ID',info)
    stamp.location=(-84,-76,0)
    label(stamp,'SCP-P001',0,22)
    key(info,1,scale=size(0))
    key(badge,1,scale=size(0))
    key(tabs,1,scale=size(0))
    def caption(pool,anchor,value,height,tint,f,stamp):
        if not value:return
        if value not in pool:
            o=node(value,anchor)
            label(o,value,0,height,tint,.045)
            key(o,1,scale=size(0))
            pool[value]=o
        o=pool[value]
        key(o,f-1,scale=size(0))
        key(o,f,scale=size(stamp))
        key(o,f+1,scale=size(0))
    # One combined mesh for the visible tiles at each sample. Its visibility
    # keys are stepped. The 3D subject, camera and letterforms remain editable.
    lastCounter=lastTitle=None
    for data in source:
        f=data['frame']
        t=(f-1)/fps
        if t<c['transfer']:continue
        s.frame_set(f)
        dev=smooth((t-c['transfer'])/c['develop'])
        w=unit((t-c['printAt'])/c['wobble'])
        kick=sin(pi*w)*exp(-2*w)
        grow=(.53+.52*dev+.19*kick)*data['size']
        angle=-radians(data['angle']-6*sin(pi*dev)+11*sin(2*pi*w)*(1-w)**2)
        dx,dy=data['x'],-(43.5*.53*(1-dev)-6*dev-16*kick+data['y'])
        vp=36*.5625/camera.data.lens/(805+92*dev)
        verts,polys,colors=[],[],[]
        def rect(x,y,width,height,a,col,alpha,dist,local=False):
            if alpha<.015 or width<=.01 or height<=.01:return
            if local:
                x,y=dx+grow*(x*cos(angle)-y*sin(angle)),dy+grow*(x*sin(angle)+y*cos(angle))
                width*=grow
                height*=grow
                a+=angle
            i=len(verts)
            for k,m in ((-1,-1),(1,-1),(1,1),(-1,1)):
                px=x+k*width*.5*cos(a)-m*height*.5*sin(a)
                py=y+m*height*.5*cos(a)+k*width*.5*sin(a)
                verts.append((px*vp*dist,py*vp*dist,-dist))
            polys.append((i,i+1,i+2,i+3))
            colors.extend([(*[(int(col[j:j+2],16)/255)**2.2 for j in (0,2,4)],alpha)]*4)
        for i,x,y,width,height,rot,alpha,col in data['tiles']:
            if width>200 and height<57:alpha*=.57
            rect(x,-y,width,height,-radians(rot),col,alpha,1.255-i*.000106)
        density=smooth((t-c['transfer'])/.21)
        rect(0,-12,377,449,0,'09061C',.46*density,1.186,True)
        for i,x,y,z,width,height,thick,rot,alpha,col in data['rails']:
            rect(x,y,width,height,radians(rot),col,alpha,1.167-z*.00068-i*.00004,True)
        rect(0,-6,354,427,0,'817D94',density,1.15,True)
        rect(0,0,352,424,0,'FFFDF6',density,1.147,True)
        rect(0,43.5,322,307,0,'918CCD' if data.get('eclipse',0)>.4 else 'B7DEF5',density,1.144,True)
        rect(0,-67.5,322,85,0,'9ABBD7',density,1.142,True)
        rect(0,-50,182,12,0,'789EBE',density,1.140,True)
        for j in range(16):
            lane=j%8
            h=27+(lane*17+9*(j+1))%37+(7-lane)*7
            x=(-148.5 if j<8 else 148.5)+(15 if j<8 else -15)*lane
            rect(x,-25+h/2,15,h,0,'5988C2',dev*.27,1.139,True)
            rect(x,-25+h-3,15,7,0,'F3FEFF',dev*.61,1.138,True)
        if dev>.6 and t<c['reveal']:
            rect(0,-148,268,39,0,'24263A',1,1.135,True)
            for i in range(9):
                x=-115+i*28.6
                for yy in (-132,-164):rect(x,yy,8,4,0,'FCF7F1',.8,1.134,True)
                rect(x,-148,24,23,0,data.get('ink','9CD7F7'),
                    .36+.60*exp(-.39*(i-data.get('dial',dev)*8)**2),1.133,True)
        for xx in (-1,1):
            for yy in (-1,1):
                rect(137*xx,43+138*yy,22,4,0,'FFFFFF',dev,1.136,True)
                rect(146*xx,43+129*yy,4,22,0,'FFFFFF',dev,1.135,True)
        if dev>.82:
            for n in range(7):
                rect(-155+8*n,-194,5,3,0,'989AB4',.8,1.138,True)
            for n,color in enumerate(('53BBD7','7198F5','E47D9E','F3B83B')):
                rect(118+11*n,-194,8,3,0,color,.91,1.138,True)
        if t>=c['reveal']:
            rect(0,-183,192,31,0,'26233D',1,1.134,True)
            rect(-84,-76,117,30,0,'26233D',1,1.133,True)
            rect(0,-372,500,58,0,'26233D',1,1.134)
        mesh=b.data.meshes.new('Exposure %03d'%f)
        mesh.from_pydata(verts,[],polys)
        mesh.update()
        attr=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
        attr.data.foreach_set('color',[q for color in colors for q in color])
        o=b.data.objects.new(mesh.name,mesh)
        s.collection.objects.link(o)
        o.parent=camera
        o.data.materials.append(material)
        for frame,hidden in ((1,True),(f,False),(f+1,True)):
            key(o,frame,hide_render=hidden,hide_viewport=hidden)
        # Camera-space portrait with parallax. Use the same articulated model.
        px,py=dx-43.5*grow*sin(angle),dy+43.5*grow*cos(angle)
        d=1.033
        look=camera.matrix_world.to_3x3()
        direction=look@rz(angle)@rx(-pi/2+.24)@rz(-.46-data.get("parallax",0))
        key(pet,f,location=camera.matrix_world@V((px*d*vp,py*d*vp,-d)),
            rotation_euler=direction.to_euler(),scale=size((38+18*dev)*grow*d*vp/(1-data['depth'])))
        key(info,f,scale=size(1 if t>=c['reveal'] else 0))
        # Allow corners to clear the title on oblique poses, as in CaptureUI.
        extent=grow*((212+17)*abs(cos(angle))+(176+17)*abs(sin(angle)))
        key(tabs,f,location=(0,335+min(57,max(0,extent+dy-280)),0),scale=size(smooth((t-c['transfer'])/.16)))
        key(badge,f,location=(0,-272-min(108,max(0,extent-dy-228))-data.get("titleDrop",0),0),scale=size(data.get('pop',0)),
            rotation_euler=(0,0,-radians(data.get('titleAngle',0))))
        val=data['counter']
        if lastCounter!=val:
            if lastCounter:
                key(counters[lastCounter],f-1,scale=size(1))
                key(counters[lastCounter],f,scale=size(0))
            caption(counters,tabs,val,73,data.get('ink','A5DFFF'),f,1)
            key(counters[val],f+1,scale=size(1))
            lastCounter=val
        name=data.get('caption')
        if name and lastTitle!=name:
            if lastTitle:
                key(labels[lastTitle],f-1,scale=size(1))
                key(labels[lastTitle],f,scale=size(0))
            caption(labels,badge,name,51 if len(name)>15 else 69,
                    {'NORMAL':'FFFFFF','SUPER RARE':'9CFF61','EPIC':'C388FF','METALLIC FRAME':'9BDEFF',
                     'GOLDEN FRAME':'FFC53A','BLACK GALACTIC FRAME':'ED9BFF'}[name],f,1)
            key(labels[name],f+1,scale=size(1))
            lastTitle=name
