const fs=require('fs')
process.chdir(__dirname)
// Embed the same 72px game sprites, leaving the full-resolution PNGs untouched.
const zlib=require('node:zlib')
const packed=Object.fromEntries([...fs.readFileSync('../src/Atlas.luau','utf8').matchAll(/(\w+)="([^"]+)"/g)].map(m=>[m[1],m[2]]))
function sprite(name){
  const source=Buffer.from(packed[name],'base64')
  const raw=Buffer.alloc(72*(1+72*4))
  for(let i=0;i<source.length;i++){
    const offset=2*i+1+Math.floor(i/144)
    raw[offset]=(source[i]>>4)*17
    raw[offset+1]=(source[i]&15)*17
  }
  const word=n=>{const b=Buffer.alloc(4); b.writeUInt32BE(n>>>0); return b}
  const chunk=(key,b)=>{
    const data=Buffer.concat([Buffer.from(key),b])
    let crc=-1
    for(const byte of data){crc^=byte;for(let i=0;i<8;i++)crc=(crc>>>1)^((crc&1)?0xEDB88320:0)}
    return Buffer.concat([word(b.length),data,word(~crc)])
  }
  return Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([word(72),word(72),Buffer.from([8,6,0,0,0])])),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]).toString('base64')
}
const ink='#12132b'
const icon=(n,x,y,d)=>'<image x="'+x+'" y="'+y+'" width="'+d+'" height="'+d+'" href="data:image/png;base64,'+sprite(n)+'"/>'
const rect=(x,y,w,h,c,r=15)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" stroke="${ink}" stroke-width="4" fill="#${c}"/>`
const text=(x,y,t,n=26)=>`<text x="${x}" y="${y}" fill="white" stroke="${ink}" stroke-width="5" paint-order="stroke" text-anchor="middle" font-family="Arial" font-size="${n}" font-weight="900">${t}</text>`
const boards={}
for(const [j,title] of ['Камеры','Индекс','Продажа','Загон','Задание','HUD','Съёмка'].entries()){
let s=rect(5,5,948,580,j>=5?'55BFFF':'1C1921',25)
if(j<5)s+=rect(12,12,934,78,j===2?'F14C41':'148EF3')+icon(['Shop','Index','Sell','Pen','Quest'][j],15,6,85)+text(185,69,title,46)+rect(871,16,67,65,'FF3939')+text(904,63,'×',44)
if(!j)['Искра','Полярис','Комета','Квазар'].forEach((n,i)=>{let x=22+i*231;s+=rect(x,110,220,450,['FFA628','26DF85','269FFF','B055FF'][i])+text(x+110,165,n,31)+icon('Camera',x+21,205,178)+icon('Dice',x+35,393,55)+text(x+129,430,'×'+[1,2,2,3][i])+rect(x+12,474,196,70,'5CDD14')+text(x+110,518,['В руках','$160','$550','$1.4K'][i])})
if(j===1){s+=rect(24,110,575,56,'349DF3')+text(303,149,'Все      •      Открытые      •      Редкие')+rect(24,180,124,320,'FFAC35')+text(85,229,'Луг')+icon('Pen',34,275,104)+rect(24,519,570,49,'383850')+text(294,555,'Открыто  1/16')+rect(622,111,307,436,'138CDD')+text(775,196,'Пиксель')+icon('Index',669,225,213);for(let i=0;i<8;i++){let x=158+i%4*111,y=181+Math.floor(i/4)*165;s+=rect(x,y,103,153,['99A7BF','68E743','2A89FF'][i%3])+text(x+51,y+92,'?',60)}}
if(j===2)s+=rect(24,111,910,101,'282632')+icon('Sell',40,121,76)+text(240,172,'$108K')+rect(519,124,389,75,'72F823')+text(710,171,'Продать выбранных (2)');if(j>1&&j<5)for(let i=0;i<3;i++){if(j===2&&i===2)continue;let y=(j===2?255:115)+i*150;s+=rect(23,y,906,134,'312F36')+icon(['Coins','Pen','Quest'][j-2],32,y+7,120)+text(331,y+79,['Доход +$12/с','Манекен','Следопыт'][j-2])+rect(660,y+30,253,77,'67DE18')+text(786,y+79,['Продать $72','Улучшить','Принять'][j-2])}
if(j>=5){s+=rect(7,272,944,307,'7BDE36');if(j===5)['Sell','Shop','Index'].forEach((n,i)=>{s+=icon(n,12,185+i*66,60)});else s+=text(480,310,'+',32)+text(480,110,'Зажми ЛКМ и веди SCP',38)+rect(44,192,16,220,'FF3F30')+text(52,171,'W')+text(52,448,'S')+text(480,230,'Максимальная дальность',20);s+=icon('Camera',430,472,95)+icon('Coins',14,516,53)+text(120,554,'$100')+icon('XP',14,458,50)+text(110,495,'0 XP')}
boards[title]='<svg xmlns="http://www.w3.org/2000/svg" width="960" height="590">'+s+'</svg>'
fs.writeFileSync(title+'.svg',boards[title])
}
fs.writeFileSync('import.js','const boards='+JSON.stringify(boards)+';const nodes=[];for(const [i,[name,svg]] of Object.entries(boards).entries()){const n=figma.createNodeFromSvg(svg);n.name=name;n.x=i%3*1020;n.y=Math.floor(i/3)*670;nodes.push(figma.createComponentFromNode(n))}figma.viewport.scrollAndZoomIntoView(nodes);figma.closePlugin()')
