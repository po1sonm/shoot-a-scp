"""A single machine. From the edge of one instant print to an eclipse above the trees."""
def finish(ctx,helpers):
 globals().update(ctx);globals().update(helpers)
 ember=hot('FF830A',2.3);aqua=hot('42F1FE',2.8);violet=hot('943FFF',2.9)
 coral=hot('FF4055',2.8);opal=hot('FEFCEF',4.8);glowgold=hot('FFBC32',2.8)
 brass=metal('D78A29');slate=metal('435270')
 group('FX 04   /   sunlight / vanes')
 # Suck grass in before a rising eject. The negative space at the centre stays clear.
 for j in range(19):
  a=tau*j/19;dist=R.uniform(2.1,4.3);s=sin(a);c=cos(a)
  o=box('Lifted turf',(dist*c,dist*s,.03),(.15,.08,.47),R.choice(['49862A','97CD34','E8F283']),None,.02)
  t=342+j%7
  move(o,(t,(c*dist,s*dist,.02)),(360,(1.7*c,1.7*s,.64)),(366,(1.15*c,s,.19)),(379,(c*4.76,s*4.21,R.uniform(2.3,4))),(396,(c*5,s*5.4,.17)))
  rot(o,(t,(34,60,0)),(379,(220,110,190)),(396,(340,265,73)))
  spans(o,(t,.0001),(353,1),(382,1),(396,.001))
 wave(368,8.1,25,[SUN,opal,ember])
 dust((0,0,.11),370,5.7,24,['FFCD73','E68B42','FDE39F'])
 sparks(None,(0,.19,3.61),370,25,27,4.68,[SUN,opal,ember])
 l=lamp('Amber footprint',(0,-.43,1.43),0,'FF9323',1.3)
 bright(l,(335,0),(360,340),(369,2210),(374,970),(403,19),(426,342),(448,1900),(459,280),(496,61),(542,0))
 for i in range(8):
  g=obj('Wake',None,(0,0,.24))
  a=tau*i/8
  pts=[];ww=[]
  for j in range(27):
   u=j/26;rad=1.85+u*3;ph=a+u*.56
   pts.append((cos(ph)*rad,sin(ph)*rad*.66,.04+u**2*(5.7+i%3)))
   ww.append(max(.001,(1-u)**.51*sin(u*pi)))
  q=line('Whisker',g,pts,ember if i%2 else SUN,.13,ww)
  t=366+i%3;spans(g,(t,.0001),(t+9,1),(t+21,1.23))
  animate(q.data,'bevel_factor_start',[(t+7,0),(t+21,1)]);gate(q,t,t+20)
 for j in range(3):
  o=arc('Tumble',None,3.53+j*.13,.059 if j else .15,[ICE,SUN,opal][j],78*j,78*j+178,(0,0,0),True,1.2)
  move(o,(382,(0,0,3.5)),(396,(0,0,4.32)),(418,(0,0,5.91)))
  rot(o,(382,(52+7*j,0,-20)),(413,(96+5*j,7,230)))
  animate(o.data,'bevel_depth',[(382,0),(391,.09 if not j else .047),(407,.082 if not j else .043),(418,0)])
  gate(o,383,417)
 group('MECHANISM   /   self-binding dark slide')
 # Four channeled rails close sequentially, followed by diamond lock plates.
 glaze=metal('78A4B5').copy();glaze.name='Heat temper / electrum'
 for f,h in [(0,'83B5CC'),(485,'84B9DD'),(508,'FFD470'),(563,'EBA532'),(690,'F28F2A'),(718,'613077'),(738,'261946'),(798,'352961'),(836,'DFC075')]:
  for inp in ['Base Color','Emission Color']:
   b=rgb(glaze);b.inputs[inp].default_value=col(h);b.inputs[inp].keyframe_insert(data_path='default_value',frame=f)
 for j in range(4):
  dy=j%2;color=glaze
  end=438+j*6;v=Vector([(0,0,1.816),(1.49,0,0),(0,0,-1.816),(-1.49,0,0)][j])
  g=obj(['Upper rail','East rail','Lower rail','West rail'][j],None,v,paper)
  w=3.61 if dy else 3.155
  box('Recess',zero,(w,.237,.213),DARK,g,.035)
  box('Faceted lip',(0,-.115,.011),(w,.148,.164),color,g,.034)
  box('Gold wire',(0,-.201,-.062),(w,.037,.029),GOLD,g,.011)
  box('Outer land',(0,-.162,.09),(w,.043,.036),GOLD,g,.012)
  box('Inlay',(0,-.191,.013),(w*.856,.023,.046),INK,g,.007)
  for side in (-1,1):
   for i in range(3):
    box('Hatch',((.18+i*.056)*side*w,-.206,.01),(.044,.025,.044),ICE if i==2 else SIL,g,.003,(0,0,0))
   box('Split pin',(side*w*.438,-.202,0),(.21,.045,.137),brass,g,.022)
  endrot=(0,j*90,0)
  rot(g,(end-19,(55*(-1 if dy else 1),j*90+32,18)),(end-6,(-11,j*90+4,4)),(end,endrot),(end+3,endrot))
  move(g,(end-19,v*1.93+Vector((0,1.45,0))),(end-8,v*1.31+Vector((0,-.05,0))),(end,v*.993),(end+2,v*1.024),(end+5,v))
  spans(g,(end-19,.00001),(end-11,.91),(end-4,1))
  setcurve(g,[end])
  sweep=box('Specular chase',(0,-.214,.022),(.32,.019,.04),opal,g,.008)
  move(sweep,(end,(-w*.45,-.219,.02)),(end+18,(w*.46,-.219,.02)),(493,(-w*.46,-.219,.02)),(511,(w*.46,-.219,.02)))
  spans(sweep,(end,.001),(end+3,1),(end+14,1),(end+18,.001),(493,.001),(496,1),(507,1),(511,.001))
  x,z=[(-1,1),(1,1),(1,-1),(-1,-1)][j];p=Vector((x*1.47,-.229,z*1.802))
  kn=obj('Cam lock',None,p,paper)
  box('Seat',zero,(.383,.16,.386),INK,kn,.047,(0,45,0))
  box('Crown',(0,-.087,0),(.314,.062,.314),GOLD,kn,.038,(0,45,0))
  cyl('Fastener',(0,-.147,0),.155,.104,slate,kn,8)
  cyl('Sapphire',(0,-.214,0),.088,.082,ICE,kn,4)
  for k in [0,1]:
   q=box('Trim',(x*(-.253 if not k else 0),.024,z*(0 if not k else -.253)),(.278,.109,.176),glaze,kn,.041,(0,k*90,0))
  t=478+j*3;move(kn,(t-16,p+Vector((x*.42,-1.81,z*.62))),(t-4,p+Vector((0,-.52,0))),(t,p),(t+2,p+Vector((0,-.037,0))),(t+5,p))
  spans(kn,(t-16,.0001),(t-8,1));setcurve(kn,[t])
  flare('Click',kn,(0,-.27,0),.55,t+1,t+10,SUN,22)
  # Edge ornaments fan out from the lock, not from the centre of the portrait.
  for k in [0,1]:
   l=obj('Folded wing',None,(0,.1,0),kn)
   cut('Fold',zero,[(0,0),(.16*x,.17*z),(.37*x,.57*z),(.044*x,.43*z),(-.061*x,.22*z)],.095,GOLD,l)
   cut('Enamel',(0,-.058,0),[(.042*x,.123*z),(.242*x,.42*z),(.089*x,.35*z)],.026,glowgold,l)
   rot(l,(497+j,(0,90*x*z,0)),(512+j,(0,(-8 if k else 56)*x*z,0)),(519+j,(0,(0 if k else 48)*x*z,0)))
   spans(l,(497+j,.0001),(510+j,1.05),(518+j,.91),(712,.91),(726,1.52),(751,1.16),(826,1))
 for j in [0,1]:
  q=lamp('Track light',(-4+j*8,-1.38,4.21),0,'FED579' if not j else '47CDFA',1.02)
  bright(q,(420,0),(442+j*5,290),(454+j*9,633),(472,54),(505,673),(525,0))
 wave(449,9,26,[ICE,opal]);sparks(paper,(0,.425,0),451,20,22,2.87,[ICE,opal],.74)
 group('FX 05  /   blade fan')
 # Rays facing away from the print. The crop travels outwards with them.
 for j in range(17):
  a=tau*(j+R.uniform(-.165,.165))/17;d=R.uniform(.72,1.2)
  p=obj('Bright blade',None,(0,.62,.21),paper)
  sz=R.uniform(.08,.31)
  o=cut('Kite',zero,[(0,1.15),(-sz*.29,2),(-sz,3.16*d),(0,4.29*d),(.62*sz,3.15*d)],.031,glowgold if j%4 else opal,p)
  o.visible_shadow=False
  t=488+j%5
  spans(p,(t,.0001),(t+12,1),(t+27,.93),(t+51,1.07),(t+84,.0001))
  rot(p,(t,(0,math.degrees(a),0)),(t+64,(7,math.degrees(a)-47,0)))
 sparks(None,(0,.27,5.54),504,22,42,7.14,[SUN,opal,ember])
 group('MECHANISM    /    the second pupil')
 # Distant occultor and twelve field blades. Front faces point toward -Y.
 iris=obj('Aperture carrier')
 poses(iris,(523,(0,14,8),(13,0,0),.00001),(552,(0,14,12.1),(14,0,0),.34),(575,(0,14,17.25),(4,0,0),.91),(596,(0,14,18.25),(1,0,0),1.01),(612,(0,12,16.9),(2,0,0),.96),(645,(0,14,18.55),(4,0,0),1.1),(689,(0,12,18.46),(-3,0,0),1.16),(711,(0,10,16.6),(-4,0,0),1.18),(718,(0,11,16.35),(0,0,0),1.04),(733,(0,16,20.73),(-2,0,0),1.81),(754,(0,18,19.84),(1,0,0),1.72),(786,(0,18,20.12),(0,0,0),1.74),(809,(0,16,19.51),(0,0,0),1.68),(837,(0,16,14),(0,0,0),.0001))
 # Sliced housing and twelve bevelled dark blades, with alternating trim.
 cyl('Eclipse',zero,9.09,1.17,'090D23',iris,72)
 for k,(rad,m) in enumerate([(8.9,glowgold),(7.39,slate),(6.97,ember),(6.48,INK),(5.96,hot('241349',1.33)),(5.65,violet),(4.98,metal('322E5F')),(4.5,aqua),(4.33,'130D36'),(3.7,hot('4851DA',2)),(2.97,'090822'),(2.6,'101326')]):
  cyl('Aperture',(0,-.63-.056*k,0),rad,.084,m,iris,64)
 rotorg=obj('Clock drive',None,zero,iris)
 rot(rotorg,(538,(0,-99,0)),(576,(0,5,0)),(607,(0,15,0)),(619,(0,38,0)),(657,(0,63,0)),(703,(0,91,0)),(721,(0,177,0)),(747,(0,268,0)),(819,(0,300,0)))
 for j in range(12):
  g=obj('Iris carriage',None,zero,rotorg);g.rotation_euler.y=radians(30*j)
  l=obj('Wing spindle',None,(0,-1.34,7.35),g)
  v=[(-1.64,-1.13),(-.93,-3.39),(2.315,-5.24),(2.23,-3.87),(1.48,-1.32),(1.28,1.37),(-.94,1.14)]
  cut('Leaf',(0,-.07*(j%2),0),v,.245,metal('233266') if j%2 else metal('36265F'),l)
  cut('Knife',(0,-.195-.07*(j%2),0),[v[1],v[2],(.2,-3.44),(-.62,-3.14)],.06,aqua if j%3 else glowgold,l)
  cut('Lacquer',(0,-.221,0),[(-.66,-.31),(-.9,-2.42),(.56,-3.46),(.29,-1.45)],.052,slate,l)
  for dz,ra,m in [(-.32,.471,brass),(-.48,.35,INK),(-.63,.203,glowgold)]:
   cyl('Hinge',(0,dz,0),ra,.17,m,l,8)
  rot(l,(551,(0,-4,0)),(590,(0,27,0)),(612,(0,-15,0)),(630,(0,21,0)),(676,(0,29,0)),(709,(0,0,0)),(717,(0,-28,0)),(727,(0,35,0)),(784,(0,20,0)),(808,(0,-14,0)))
  p=obj('Yoke',None,(0,0,8.29),g)
  cut('Shoulder',zero,[(-2.03,0),(-3.61,2.76),(-1.11,2.33),(.32,4.28),(1.17,1.42),(2.05,.13)],.91,DARK,p)
  cut('Beaded gold',(0,-.49,0),[(-.89,.58),(.33,3.96),(.52,1.24),(.16,.3)],.12,GOLD,p)
  cut('Lightpipe',(0,-.59,0),[(-.41,.56),(.13,2.35),(.16,.58)],.052,glowgold if j%2 else aqua,p)
  move(p,(556,(0,0,4)),(578+j%4,(0,0,8.6)),(603,(0,0,8.17)),(609,(0,0,7.3)),(624,(0,0,8.95)),(658,(0,0,8.18)),(682,(0,0,9.03)),(714,(0,0,6.74)),(730,(0,0,9.01)),(788,(0,0,8.4)))
 core=obj('Living lens',None,(0,-2,0),iris)
 for i,(rad,m) in enumerate([(2.46,aqua),(2.21,hot('147CD3',1.8)),(1.59,'090D27'),(.96,violet),(.829,'070922')]):
  cyl('Pupil',(0,-i*.068,0),rad,.08,m,core,48)
 box('Catchlight',(-.88,-.51,1.23),(.64,.1,.67),opal,core,.05)
 move(core,(561,(0,-2,0)),(601,(0,-2,-.33)),(608,(.77,-2,0)),(629,(-.7,-2,.1)),(652,(0,-2,-.74)),(702,(0,-2,0)))
 spans(core,(556,.19),(577,1),(604,1.1),(610,.39),(623,1.16),(677,1.06),(699,.84),(714,.052),(721,1.41),(781,.97))
 flare('Catch',iris,(0,-2.63,0),5.3,577,593,opal,-33)
 flare('Slit',iris,(0,-2.8,0),11.2,614,627,aqua)

 group('FX 06   / gravity reversal')
 # Debris rises from beyond parapets, pauses then is snatched backwards into the iris.
 for j in range(45):
  k=R.uniform(.25,1.22);side=(-1)**j;start=R.randint(569,648)
  o=box('Drift',(0,0,0),(k*.83,k*.93,1.34*k),R.choice([slate,DARK,GOLD,brass,'495B67']),None,.057)
  x=side*R.uniform(7,15);y=R.uniform(0,17);z=R.uniform(7,20)
  move(o,(start,(x,y,.09)),(start+42,(x,y,z*.61)),(691,(x*1.24,y,z*1.26)),(710,(x*.87,9,16)),(720,(0,12,15)))
  spans(o,(start,.0001),(start+9,.97),(696,1.12),(720,.0001))
  rot(o,(start,zero),(686,(R.uniform(-250,360),R.uniform(50,200),95)),(717,(209,346,330)))
 for j in range(54):
  p=(R.uniform(-36,36),R.uniform(8,19),R.uniform(3,41));q=gem('Starlight',p,(.001,)*3,R.choice([ICE,opal,SUN,violet]))
  k=R.uniform(.036,.113)
  spans(q,(560+j,.001),(618+j,k),(683+j%9,k*.4),(702,k),(720,.001),(746,k),(810,k),(834,.0001))
  move(q,(563,p),(686,(p[0]+3,p[1],p[2]+4)),(719,(p[0]*.2,p[1],p[2]*.23+12)),(748,p),(827,(p[0]-7,p[1],p[2]+6)))
 for j in range(3):
  g=obj('Off axis',None,(0,11.41,18))
  rot(g,(572,(j*17,-40,0)),(686,(j*19,61,14)),(727,(j*11,176,20)),(825,(j*9,256,29)))
  spans(g,(585+j*7,.001),(641,1),(696,1.11),(719,.38),(740,1.83),(798,1.74),(833,.001))
  for a in range(3):
   arc('Aperture trail',g,13+j*.66,.098+.03*j,[aqua,glowgold,violet][j],a*120+j*20,89+a*120+j*20,(0,0,0),True,1.2)
 for j in range(2):
  p=lamp('Shifting spill',((-1)**j*6,-3,11),0,'02C5FF' if j else 'FF487D',2.13)
  bright(p,(520,0),(582,1567),(613,3452),(641,2020),(687,4135),(711,0),(723,10645),(740,6388),(778,7511),(832,0))
 group('FX 07   / last exposure')
 sparks(None,(0,1,11),728,47,39,19,[aqua,opal,coral,SUN,violet],1.3)
 flare('Caustic',None,(0,-3.31,9.14),12,717,726,opal,78)
 wave(728,21,42,[glowgold,opal,aqua])
 dust((0,0,.23),731,10.8,21,['BE7B97','745987','74606E'])
 for j in range(10):
  a=tau*j/10;k=R.uniform(11.4,16.1)
  g=obj('Column',None,(k*cos(a),(7.6+6.68*sin(a)),0))
  th=[aqua,glowgold,coral,opal,violet][j%5]
  o=cut('Shutter streak',zero,[(-.014,0),(-.38,7),(-.1,36),(0,48),(.18,36),(.095,11)],.08,th,g)
  o.visible_shadow=False
  o=box('Edge streak',(.6,0,17),(.058,.06,32),opal,g)
  o.visible_shadow=False
  t=740+(j*17)%39
  spans(g,(t,.0001),(t+5,(1.24,1,.95)),(t+11,(.65,1,1)),(804,(.83,1,.93)),(818,(.001,.001,1.2)))
  rot(g,(t,(1,cos(a)*8,0)),(806,(2,-cos(a)*3,0)))
 # Broad twin arcs are coiled in actual 3D. Their front pass is below the portrait.
 for side in (0,1):
  a=obj('Spool',None,(0,0,10.9+side*2))
  for j in range(3):
   pts=[];rad=[]
   for i in range(121):
    u=i/120;v=-pi*.93+u*pi*2.21+side*pi
    rr=14+1.6*cos(v+side)+j*.36
    pts.append((rr*cos(v),rr*sin(v)*.63,4.4*sin(v)+1.7*cos(v)*(1-2*side)+j*.27))
    rad.append(.02+sin(pi*u)**.53)
   o=line('Afterimage',a,pts,([opal,aqua,violet] if side else [glowgold,ember,opal])[j],(.21,.103,.037)[j],rad)
   t=783+side*8+j
   animate(o.data,'bevel_factor_end',[(t,0),(t+15,1)])
   animate(o.data,'bevel_factor_start',[(t+17,0),(t+37,1)])
   gate(o,t,t+37)
  move(a,(780,(0,.5,7.1)),(804,(0,.5,9+side*2)),(824,(0,.5,12+side*3)))
  rot(a,(770,(2,6,12)),(825,(9,-9,-9)))
 for side in (-1,1):
  flare('Polish',paper,(side*1.45,-.53,side*1.71),.61,826+side*3,839,SUN,-28)
 # Cut the invisible effects out of the BVH before / after their shot.
 for c in S.collection.children:
  if c.name.startswith(('FX 04','MECHANISM','FX 05','FX 06','FX 07')):
   for o in c.objects:
    if o.type not in ('MESH','CURVE') or (o.animation_data and o.animation_data.action and any(f.data_path=='hide_render' for f in o.animation_data.action.fcurves)):continue
    gate(o,339,844)
