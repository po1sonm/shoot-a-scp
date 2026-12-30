const fs=require("node:fs")
class Node{
 children=[];x=0;y=0;strokes=[]
 appendChild(n){this.children.push(n)}
 resize(w,h){this.width=w;this.height=h}
 createInstance(){return this}
 get width(){return this.text?this.characters.length*this.fontSize*.59:this.w}
 set width(w){this.w=w}
 get height(){return this.text?this.fontSize:this.h}
 set height(h){this.h=h}
 render(){
 const fill=this.fills[0].color, stroke=this.strokes.length?'#162240':'none'
 if(this.text)return `<text x="${this.x}" y="${this.y+this.fontSize*.85}" font-family="Inter,Arial" font-weight="900" font-size="${this.fontSize}" fill="${fill}" stroke="${stroke}" stroke-width="3" paint-order="stroke">${this.characters}</text>`
 return `<g transform="translate(${this.x} ${this.y})"><title>${this.name}</title><rect width="${this.width}" height="${this.height}" rx="14" fill="${fill}" stroke="${stroke}" stroke-width="3"/>${this.children.map(n=>n.render()).join('')}</g>`
 }
}
const figma={currentPage:new Node,createFrame:()=>new Node,createComponent:()=>new Node,createText:()=>Object.assign(new Node,{text:true}),loadFontAsync:async()=>{},util:{rgb:s=>s},viewport:{scrollAndZoomIntoView(){}}}
eval(fs.readFileSync(__dirname+'/figma.js','utf8')).then(()=>{const panels=figma.currentPage.children.filter(n=>n.width>600)
fs.writeFileSync(__dirname+'/SCPPhoto.svg','<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -10 2220 1920" width="2220" height="1920">'+panels.map(n=>n.render()).join('')+'</svg>')})
