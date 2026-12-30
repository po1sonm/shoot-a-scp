// Figma development console — run once in an empty Design page.
(async()=>{
const scene=figma.createFrame();scene.name="Exposure / Normal"; scene.resize(1040,850);scene.x=0;scene.y=0
const ids=[scene.id]; const fill=h=>[{type:"SOLID",color:figma.util.rgb("#"+h)}]
scene.fills=fill('171A34')
function box(parent,name,x,y,w,h,r,c){const a=figma.createRectangle();parent.appendChild(a);a.name=name;a.resize(w,h);a.x=x;a.y=y;a.cornerRadius=r;a.fills=fill(c);ids.push(a.id);return a}
const fonts=await figma.listAvailableFontsAsync()
const bold={family:"Inter",style:"Black"}, headline=fonts.find(f=>f.fontName.family==='Fredoka One')?.fontName||bold
await figma.loadFontAsync(bold);await figma.loadFontAsync(headline)
function label(parent,x,y,w,h,value,size,col,font=bold,line=0){const n=figma.createText();parent.appendChild(n);n.fontName=font;n.characters=value;n.fontSize=size;n.textAlignHorizontal='CENTER';n.textAlignVertical='CENTER';n.textAutoResize='NONE';n.resize(w,h);n.x=x;n.y=y;n.fills=fill(col);if(line){n.strokes=fill('0E0A20');n.strokeAlign='OUTSIDE';n.strokeWeight=line;n.strokeJoin='ROUND'}ids.push(n.id);return n}
const print=figma.createComponent();print.name="Instant film / Pixel";scene.appendChild(print);print.resize(352,424);print.fills=fill("FFFDF6");print.cornerRadius=11;print.x=344;print.y=207;print.clipsContent=false;ids.push(print.id)
print.effects=[{type:"DROP_SHADOW",color:{r:0,g:0,b:0.03,a:.64},offset:{x:0,y:13},radius:21,visible:true,blendMode:"NORMAL"}]
box(print,'Emulsion',15,15,322,307,5,'B7DEF5')
box(print,'Horizon',15,237,322,85,5,'9ABBD7')
box(print,'Ground',87,257,178,11,5,'789EBE')
for(let i of [0,1])box(print,'Foot',114+84*i,222,39,39,2,'27243D')
box(print,"Pixel / shadow",101,101,161,139,3,'3171CF')
box(print,"Pixel / body",101,101,143,130,3,'60A9FB')
box(print,"Light",101,95,161,12,2,'94D5FF')
for(let i of [0,1]){box(print,'Visor',121+52*i,147,51,46,3,'201B34');box(print,'Eye',137+52*i,156,15,25,2,'E6FFFF')}
for(let x of [30,322])for(let y of [30,307]){box(print,'Focus',x===30?x:x-18,y,22,4,2,'FFFFFF');box(print,'Focus',x,y===30?y:y-18,4,22,2,'FFFFFF')}
box(print,'ID',31,273,121,26,6,'282845')
label(print,31,273,121,26,'SCP-P001',15,'FFFFFF')
label(print,10,326,332,51,'Пиксель',36,'25223F')
box(print,'Class',80,380,192,31,12,'26233D')
label(print,80,380,192,31,'Обычный',20,'E4E9F4')
label(scene,140,45,760,82,'[1 in ≈3.33]',62,'A8EFFF',headline,5)
label(scene,190,124,660,30,'Вид в зоне',19,'D0E2FF')
label(scene,150,665,740,65,'NORMAL',55,'FFFFFF',headline,5)
box(scene,'Exposure values',279,750,482,62,20,'292846')
label(scene,279,750,241,62,'Luck ×1',32,'FFE872')
label(scene,520,750,241,62,'$4/с',32,'89FF72')
figma.viewport.scrollAndZoomIntoView([scene]);return {ids}
})()
