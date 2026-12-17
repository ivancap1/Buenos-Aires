// node balcones.cjs /ruta/a/dist. Extrae la forja, el friso y las telas del juego web.
// Los vértices conservan las dimensiones métricas y las UV repetidas de cada pieza.
'use strict'
const fs = require('fs'), path = require('path')
const {createCanvas,ImageData,loadImage}=require('@napi-rs/canvas')
const dist=process.argv[2], out=path.join(__dirname,'../GodotBollini/datos/balcones')
fs.mkdirSync(out,{recursive:true})
const leer=k=>fs.readFileSync(path.join(dist,k+'.js'),'utf8')
const fuente=leer('balcones')
 .replace('g=surface(w,h)','g=surface(w*2,h*2);g.scale(2,2)')
 .replace('plano(l+.037,r-.037,base-.067,0,t-.043,oscuro)', 
   'face(p(l+.037,base-.067,0),p(r-.037,base-.067,0),p(r-.037,base-.067,t-.043),p(l+.037,base-.067,t-.043),intrados(true))')
 .replace('const partes=cerca?3:1','const partes=cerca?8:1')
 .replace('k%2?.038:-.024','Math.sin(k*2.34)*.028')
 .replace('k%2?.026:-.008','Math.sin(k*1.7)*.014')
 .replaceAll('.003)/6','.00015)/6')
 .replace('const sombra=g.createLinearGradient(0,0,128,0)',`
   // Cuellos, puños, dobleces, bolsillos y costuras.
   g.lineWidth=1.4; g.strokeStyle='#1a132947';g.beginPath()
   if(n==2){
     g.moveTo(16,18); g.quadraticCurveTo(36,33,34,10)
     g.moveTo(89,9);g.quadraticCurveTo(91,32,114,17)
     for(const x of [17,111]){g.moveTo(x,3);g.lineTo(x,183)}
   }else if(n<4){
     g.moveTo(40,6);g.quadraticCurveTo(64,40,87,6)
     g.moveTo(1,71);g.lineTo(22,87);g.moveTo(105,89);g.lineTo(126,73)
     g.moveTo(21,178);g.lineTo(109,178)
   }
   g.stroke()
   const sombra=g.createLinearGradient(0,0,128,0)`)
const {faces,balcon,face,rgb,plano}=new Function('OffscreenCanvas',
 leer('render').split('function camera(')[0]+fuente+
 '\nreturn {faces,balcon:balconPorteño,face,rgb,plano:upright}')(function(w,h){return createCanvas(w,h)})
const atlas=createCanvas(2048,2048), g=atlas.getContext('2d')
g.fillStyle='white';g.fillRect(0,1960,80,80)
const ranuras={
 '1536,384':[[8,8]],'768,256':[[8,408],[792,408]],
 '512,144':[[8,680]],'512,384':[[536,680],[1064,680]],
 '512,480':[[8,1080],[536,1080],[1064,1080],[1300,1564]]
}
const ids=new Map()
function recorte(m){
 if(m.plain!==undefined)return [32,1992,4,4]
 if(m.ventana)return [8+418*m.i,1576,418,383]
 const {d,w,h}=m.levels[0]
 if(!ids.has(d)){
   const [x,y]=ranuras[[w,h]].shift()
   g.putImageData(new ImageData(new Uint8ClampedArray(d.buffer),w,h),x,y)
   ids.set(d,[x,y,w,h])
 }
 return ids.get(d)
}
const mezcla=(a,b,t)=>a.map((x,k)=>x+(b[k]-x)*t)
function modelo(i){
 faces.length=0
 const clasico=i<6,uso=['ropa','ropa','plantas','plantas','plantas','libre','ropa','plantas','libre'][i]
 const codigo=[97,3*512+396,7,352,714,911,5*512+199,305,990][i]
 const t=clasico?.958:1.06
 balcon({fondo:(u,v)=>[u,v+.018],l:-1.36,r:1.36,t,y:0,d:1,clasico,codigo,uso})
 // Piedra París. Frontón y pilastras proyectan el dintel por delante del vidrio.
 plano(-1.6,.023,1.6,.023,-.185,3.155,{ventana:true,i:i%3})
 const madera=rgb(82,63,50), sombra=rgb(68,55,49), dorado=rgb(163,141,114)
 for(const x of [-.55,0,.55]) {
   plano(x-.027,.091,x+.027,.091,.12,2.26,madera)
   for(const a of [x-.027,x+.027])plano(a,.024,a,.091,.12,2.26,sombra)
 }
 for(const h of [.15,.59,1.20,1.76,2.26])plano(-.55,.079,.55,.079,h-.02,h+.02,madera)
 for(const [h,w,d] of [[.01,.95,.18],[2.32,.69,.14],[3.04,1.585,.11]]){
   plano(-w,d,w,d,h,h+.077,dorado)
   face([-w,h,.024],[w,h,.024],[w,h,d],[-w,h,d],sombra)
   for(const a of [-w,w])plano(a,.024,a,d,h,h+.077,dorado)
 }
 const pos=[],uv=[],uv2=[],color=[]
 for(const f of faces){
   const m=f.mat, [x,y,w,h]=recorte(m)
   const tela=w===1536, planta=h===480
   const [a,b,c,d]=f.verts
   const franjas=Math.max(1,Math.ceil(b[3]))
   const rgba=m.plain??-1,matiz=[0,8,16].map(k=>Math.pow((rgba>>>k&255)/255,2.2))
   for(let q=0;q<franjas;q++){
     const xy=(u,v)=>{
       const t=franjas===1?u:Math.min(1,(u+q)/b[3])
       const p=mezcla(mezcla(a,b,t),mezcla(d,c,t),v)
       if(tela)p[2]+=.026*Math.sin(v*Math.PI)
       pos.push(...p.slice(0,3))
       uv.push((x+.5+(w-1)*(p[3]-q))/2048,(y+.5+(h-1)*p[4])/2048)
       uv2.push(tela?v:planta?.25*v:0,m.ventana?1:m.plain!==undefined?.5:0)
       // Oclusión de la cornisa y del borde en contacto con el muro.
       const oclusion=m.ventana?(.86-.17*(1-v)):
         tela?(.875+.115*Math.sin(p[0]*33.5)):
         planta?1:(.77+.23*Math.min(1,Math.max(0,p[2])))
       color.push(...matiz.map(k=>k*oclusion),1)
     }
     const filas=tela?4:1
     for(let j=0;j<filas;j++){
       xy(0,j/filas);xy(1,j/filas);xy(1,(j+1)/filas);xy(0,(j+1)/filas)
     }
   }
 }
 return [Buffer.from(new Uint32Array([pos.length/3]).buffer),...[pos,uv,uv2,color].map(a=>Buffer.from(Float32Array.from(a).buffer))]
}
async function generar(){
 const piedra=await loadImage(path.join(dist,'assets/piedra-paris.png'))
 g.drawImage(piedra,0,0,1254,383,8,1576,1254,383)
 const modelos=Array.from({length:9},(_,i)=>modelo(i))
 fs.writeFileSync(path.join(out,'modelos.bin'),Buffer.concat(modelos.flat()))
 fs.writeFileSync(path.join(out,'forja.webp'),atlas.toBuffer('image/webp',95))
 console.log('Caras por modelo',modelos.map(p=>p[0].readUInt32LE()/4))
}
generar().catch(e=>{console.error(e);process.exitCode=1})
