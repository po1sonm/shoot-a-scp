"""The same glass aperture changes scale from the camera to the valley."""
def build(ctx):
 globals().update(ctx)
 def cut(n,p,verts,thick,m,a):
  pts=[(x,y,z) for y in (-thick/2,thick/2) for x,z in verts];k=len(verts)
  faces=[list(range(k)),list(reversed(range(k,2*k)))]+[(j,(j+1)%k,(j+1)%k+k,j+k) for j in range(k)]
  o=put(n,geom(n,pts,faces),m,p,a)
  if thick>.08:
   md=o.modifiers.new('Honed edges','BEVEL');md.width=min(.045,thick*.17);md.segments=2
  return o
 def line(n,a,pts,mat,width,radii=None):
  cu=bpy.data.curves.new(n,'CURVE');cu.dimensions='3D';cu.resolution_u=1;cu.bevel_depth=width;cu.bevel_resolution=1;cu.use_fill_caps=True
  sp=cu.splines.new('POLY');sp.points.add(len(pts)-1)
  for j,p in enumerate(pts):
   sp.points[j].co=tuple(p)+(1,);sp.points[j].radius=radii[j] if radii else 1
  cu.materials.append(mat);o=obj(n,cu,zero,a);o.visible_shadow=False;return o
 def arc(n,a,rr,width,m,aa,bb,tilt=(0,0,0),taper=True,dy=0):
  pts=[];u=[];N=44
  for i in range(N+1):
   t=i/N;angle=radians(aa+(bb-aa)*t);r=rr*(.955+.045*t) if taper else rr
   pts.append((r*cos(angle),dy*(t-.5),r*sin(angle)))
   u.append(max(.003,sin(pi*t)**.55*(.48+t)) if taper else 1)
  o=line(n,a,pts,m,width,u);o.rotation_euler=tuple(map(radians,tilt));return o
 def flare(n,a,p,size,f,end,tint,spin=0):
  g=obj(n,None,p,a)
  for j,ang in enumerate([0,90,42,-42]):
   h=size*[1,.54,.33,.22][j];w=h*(.034 if j!=1 else .049)
   o=cut(n,zero,[(-h,0),(-w,w),(0,w*1.51),(w,w),(h,0),(w,-w),(0,-w*1.51),(-w,-w)],.017,tint,g)
   o.rotation_euler.y=radians(ang);o.visible_shadow=False
  spans(g,(f-4,.001),(f,1),(f+3,.48),(end,.0001));rot(g,(f-4,(0,spin-7,0)),(end,(0,spin+14,0)))
  return g
 def sparks(a,p,frame,n,length,radius,mats,vel=1):
  for j in range(n):
   w=tau*(j+R.uniform(-.38,.38))/n;k=R.uniform(.51,1.13)
   d=Vector((cos(w),R.uniform(-.63,.42),sin(w)))
   st=Vector(p)+d*radius*.4;d=d*radius*k
   start=frame+R.randint(-2,3);t=R.randint(9,length)
   o=gem('Fleck',st,(.001,)*3,R.choice(mats),a,1)
   o.rotation_euler=d.to_track_quat('Z','Y').to_euler();o.visible_shadow=False
   v=R.uniform(.006,.021)*radius;spans(o,(start,.0001),(start+2,(v,v,7*v*vel)),(start+t//2,(v*.58,v*.58,v*2.2)),(start+t,.0001))
   move(o,(start,st),(start+t//2,st+d*.67),(start+t,st+d+Vector((0,0,-.33*radius))))
 def dust(p,f,reach,count,tone):
  for i in range(count):
   a=tau*i/count+R.random()*.29
   x,y=cos(a),sin(a)
   k=R.uniform(.12,.34)*sqrt(reach)
   t=f+R.randint(0,4);p0=Vector(p)+Vector((x*.38,y*.2,0))
   o=gem('Dust / warm',p0,(.001,)*3,R.choice(tone),None,1)
   move(o,(t,p0),(t+7,p0+Vector((x*reach*.64,y*reach*.41,R.uniform(.11,.48)))),(t+R.randint(17,29),p0+Vector((x*reach,y*reach*.63,.065))))
   spans(o,(t,.0001),(t+4,(k,k*.7,k*.57)),(t+10,(k*1.32,k,k*.48)),(t+19,.0001))
   rot(o,(t,zero),(t+20,(72,-91,72)))
 def wave(f,reach,decay,tints):
  for j in range(6):
   g=obj('Skipping wake',None,(0,.1,.103+.026*j))
   o=arc('Grass skim',g,1,.012+j%2*.011,tints[j%len(tints)],j*60+R.randint(0,14),j*60+R.randint(42,83),(90,0,0))
   t=f+j%3
   spans(g,(t-1,.0001),(t+2,(reach*.32,reach*.29,.8)),(t+int(decay*.52),(reach*.83,reach*.67,1.1)),(t+decay,(reach,reach*.79,.02)))
   rot(g,(t,zero),(t+decay,(0,0,26)))
   gate(o,t,t+decay-2)
 group('FX 01   /   shutter follows the throw')
 for i in (0,1):
  # Sweep tangent follows the tumbling rim. Ends stay well outside the player's face.
  g=obj('Arc of glass',None,zero,camtool)
  o=arc('Aerial glint',g,1.68+i*.19,.034 if i==0 else .012,ICE if not i else WHT,-115,34,(-4,0,52))
  spans(g,(54,.001),(63,.96),(69,1.03),(76,1),(85,.001))
  rot(g,(56,(0,0,-56)),(69,(0,66,-52)),(86,(0,190,-64)))
  gate(o,55,85)
 flare('Body sync',camtool,(0,.74,.79),1.63,15,21,WHT,-13)
 flare('Gate sync',camtool,(0,1.62,.1),2.38,130,139,WHT)
 sparks(None,(0,-16.53,6.62),68,14,22,1.86,[WHT,ICE,SUN],.7)
 for p,sz in [((-.6,-11.12,3.88),.34),((.6,-11.16,3.19),.2)]:
  flare('Ivory glint',None,p,sz,191,200,SUN,-30)
 sparks(None,(0,-11,3.62),188,13,16,.94,[SUN,WHT],.67)
 # Iris energy is attached to the physical lens. Slide one end through a fixed tube.
 group('FX 02   /   optical draw')
 S.frame_set(211);source=lens.matrix_world.translation.copy()
 end=Vector((0,-.69,1.54));v=end-source
 beam=obj('Travel | lens to iris',None,source);beam.rotation_euler=v.to_track_quat('Y','Z').to_euler()
 def travel():
  spans(beam,(204,.00001),(210,(.41,.008,.41)),(218,(1,.163,1)),(233,(.92,.717,.92)),(244,1),(247,1),(254,(.0001,1,.0001)))
 travel()
 L=v.length
 line('Optical axis',beam,[zero,(0,L,0)],WHT,.105)
 for j in range(5):
  pts=[];rad=[]
  for k in range(71):
   t=k/70;a=t*tau*(1.4+j%3*.32)+j*tau/5;rr=.176+.176*sin(pi*t)**2
   pts.append((rr*cos(a),L*t,rr*sin(a)));rad.append(.18+.8*sin(pi*t)**.8)
  o=line('Helical field',beam,pts,[ICE,WHT,hot('22AAFF',2.8),ICE,ICE][j],.047 if j!=1 else .02,rad)
  rot(o,(206,zero),(252,(0,580,0)))
 front=obj('Wave front',None,(0,L,0),beam)
 gem('Travelling caustic',zero,(.4,.24,.4),WHT,front,2)
 for j in range(3):arc('Iris fragment',front,.52,.053,ICE,j*120,j*120+84)
 l=lamp('Travel spill',zero,540,'10EEFF',.56,a=front)
 bright(l,(202,0),(212,388),(236,700),(244,1380),(253,0))
 for j in range(20):
  t=211+j;theta=R.uniform(0,6.28);x=cos(theta)*R.uniform(.38,.8);z=sin(theta)*.71
  o=gem('Ion',zero,(.0001,)*3,ICE if j%3 else WHT,beam)
  move(o,(t,(x,0,z)),(t+11,(.61*x,L,.61*z)))
  spans(o,(t,.0001),(t+5,(.026,.64,.026)),(t+11,.0001))
 for j in range(4):
  o=arc('Capacitor',None,.62+.15*j,.046,ICE if j%2 else WHT,61*j,61*j+106)
  o.location=source+Vector((0,j*.33,0));spans(o,(201+j,.0001),(211+j,1.4),(220+j,.0001))
  rot(o,(201+j,zero),(222+j,(0,-212,0)))
 group('FX 03   /   contact and fold')
 glow=lamp('Silver spill',(.39,-1.85,2.61),0,'44EDFF',1.27)
 bright(glow,(239,0),(245,1700),(251,390),(259,85),(271,299),(278,850),(284,0))
 flare('Impact line',None,(0,-1.37,1.84),4,245,255,WHT,-14)
 sparks(None,(0,-.29,1.67),245,27,25,2.7,[ICE,SUN,WHT])
 wave(247,5.1,17,[ICE,WHT])
 dust((0,0,0),251,3.14,12,['91B751','BBEF72','64C95A'])
 for j in range(6):
  tilt=R.uniform(-31,31)
  o=arc('Convergence',None,1,.036,ICE if j%2==0 else WHT,j*60,j*60+75)
  move(o,(243,(0,.12,1.65)),(261,(0,.17,1.79)),(280,(0,.2,2.5)))
  spans(o,(242,.001),(247,1.73),(255,2.23+j*.031),(265,2.02),(274,1.58),(282,.0001))
  rot(o,(244,(tilt,-30,tilt)),(265,(tilt*.47,-133,0)),(281,(tilt,-325,13)))
 for i in range(18):
  a=R.uniform(0,tau);d=R.uniform(1.8,2.85);t=R.randint(253,264)
  o=gem('Draw in',zero,(.001,)*3,R.choice([ICE,hot('80BFFF',2),SUN]))
  move(o,(t,(d*sin(a),-1,1.87+d*cos(a))),(t+9,(d*sin(a+1.25),.4,1.99+d*cos(a+1.25))),(281,(0,.13,2.46)))
  spans(o,(t,.0001),(t+5,.067),(276,.064),(282,.001))
 for j in range(1):
  o=box('Film edge',(0,-.18,0),(2.62,.032,.039),WHT,paper)
  move(o,(276,(0,-.178,-.99)),(286,(0,-.178,1.45)),(303,(0,-.178,1.45)),(315,(0,-.178,-1.039)))
  spans(o,(274,.0001),(277,1),(284,1),(288,.0001),(304,.0001),(307,1),(314,1),(316,.0001))
  if j:o.location.y=-.189;o.data.materials[0]=ICE
 dust((-.87,.14,.12),300,3,17,['BBDA68','C2EF7A','D4BE78'])
 wave(300,3.15,15,[SUN,hot('EBFD92')])
 sparks(paper,(0,-.07,.3),309,16,17,2.15,[WHT,SUN],.48)
 if '--first' not in sys.argv:
  from iris import finish
  finish(globals(),locals())
