(async()=>{const page=figma.currentPage;page.name="SCP Photo • UI"
const font={family:'Inter',style:'Black'};await figma.loadFontAsync(font)
function paint(c){return [{type:'SOLID',color:figma.util.rgb('#'+c)}]}
function rect(p,x,y,w,h,c,name,comp=false){
const f=comp?figma.createComponent():figma.createFrame();p.appendChild(f);f.name=name;f.resize(w,h);f.x=x;f.y=y;f.fills=paint(c);f.cornerRadius=14;f.strokes=paint('162240');f.strokeWeight=3;return f}
function label(f,s,z=20){const t=figma.createText();f.appendChild(t);t.fontName=font;t.fontSize=z;t.characters=s;t.fills=paint('FFFFFF');t.strokes=paint('162240');t.strokeWeight=2;t.strokeAlign='OUTSIDE';t.x=(f.width-t.width)/2;t.y=(f.height-t.height)/2;return t}
const names=['Альбом','Загон','Камеры','Индекс','Задание','СНИМАТЬ'],colors=['FF9C28','4FE567','23BCFF','AC71FF','FF567E','FFAE1A']
const hud=rect(page,0,0,1280,720,'87D8FF','HUD')
rect(hud,0,290,1280,430,'91E738','Поле').strokes=[]
for(let i=0;i<6;i++){const b=rect(page,1340,70*i,i===5?290:146,52,colors[i],names[i],true);label(b,names[i]);const inst=b.createInstance();hud.appendChild(inst);inst.x=i===5?495:18;inst.y=i===5?643:190+i*62}
label(rect(hud,418,16,444,42,'27BAFF','XP'),'Искра   •   60 XP   •   236 м')
label(rect(hud,1004,18,258,46,'39D965','Баланс'),'$1.2K   +$25/с')
const sets=[['Свободные снимки  2/80|Продать все','Пиксель   •   Неон   +$9/с|В загон','Клякса   •   Золото   +$16/с|В загон'],['Манекен   +10 XP|Тренировка','Манекен  •  Ур. 1|↑ $60','Вместимость  •  Ур. 1|↑ $80','Мой загон  2/2|К загону'],['Искра   •   Удача ×1|В руках','Полярис   •   Удача ×2|$120','Комета   •   Удача ×3|$450','Квазар   •   Удача ×5|$1.2K'],['Лаймовый луг  2/8|+$500','SCP-P001   •   Пиксель','SCP-P002   •   Клякса','SCP-P003   •   ???'],['Янтарный каньон  •  от 60 XP|К следопыту','Сними 3 объекта в каньоне  2/3|Забрать $600'],['Лаймовый луг   •   27 м|Дальше','Янтарный каньон   •   243 м|Ближе']]
sets.forEach((rows,i)=>{const f=rect(page,i%3*745,800+Math.floor(i/3)*570,696,514,'E8F7FF',names[i]);label(rect(f,14,12,604,48,'20B7FA','Заголовок'),names[i].toUpperCase()+'   •   SCP PHOTO');label(rect(f,630,12,50,48,'FF4363','Закрыть'),'×');rows.forEach((s,j)=>{let [a,b]=s.split('|');const row=rect(f,17,78+73*j,652,62,colors[(i+j)%6],a);label(row,a,18).x=14;if(b)label(rect(row,476,7,168,48,'4CE76B','Действие'),b,16)})})
figma.viewport.scrollAndZoomIntoView(page.children);return page.children.map(f=>f.id)})()
