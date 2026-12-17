'use strict'
// node baldios.cjs /ruta/a/dist. Exporta los cercos de la v32 en coordenadas de Godot.
const fs=require('node:fs'),path=require('node:path')
const {createCanvas,ImageData,loadImage}=require('@napi-rs/canvas')
const dist=process.argv[2]
const dir=path.resolve(__dirname,'../GodotBollini/datos/baldios')
const fuente=nombre=>fs.readFileSync(path.join(dist,nombre+'.js'),'utf8')
const W=4096,H=2048
const atlas=createCanvas(W,H),g=atlas.getContext('2d')
const granito=fuente('nivel').split('const g=surface(1024,128)')[1].split('\n}\nfunction makeCurbs')[0]
// En la edición del barrio, las tres etiquetas del remate se imprimen en castellano.
const afiches=fuente('afiches')
 .replace("Arial, Helvetica, sans-serif","DejaVu Sans, Arial, sans-serif")
 .replace("letra(g,0,0,'OFERTA',16,63,papel)",`letra(g,0,0,'OFERTA',16,63,papel)
     g.restore()
     g.save()
     g.translate(262,y+174)
     g.rotate(-.022)
     caja(g,0,0,178,32,'#90282c')
     letra(g,89,16,['SIN MIOPÍA','COMO NUEVOS','EN BUEN ESTADO'][t],16,155,papel)
     caja(g,8,34,162,34,'#f4d53c')
     letra(g,89,50,'¡SÓLO POR HOY!',12,143,'#622126')`)
const web=new Function('OffscreenCanvas',
 fuente('render').split('function camera(')[0]+
 '\n{const g=surface(1024,128)'+granito+'}\n'+
 ['solares','afiches','chapas','baldios'].map(n=>n==='afiches'?afiches:fuente(n)).join('\n')+
 '\nlet localX,localZ;function nearby(x,z){return x===localX&&z===localZ}\n'+
 'return {solaresBA,pictures,dibujar(q){localX=q.x;localZ=q.z;faces.length=0;baldiosBA.preparar();baldiosBA.dibujar();return faces}}'
)(function(w,h){return createCanvas(w,h)})
const cajones={
 '480x640':[8,8,8,496,656,16],
 '338x572':[8,1320,8,354,588,8],
 '40x536':[2840,1320,8,56,552,8],
 '44x704':[3288,1320,8,60,720,8],
 '192x48':[3768,1320,1,208,64,4],
 '160x120':[3768,1576,1,176,136,3],
 '64x64':[3980,1320,1,80,80,1],
 '432x88':[8,1910,1,448,104,1],
 '1024x128':[456,1912,1,1040,144,1],
}
const cache=new Map(), cant={}
g.fillStyle='white';g.fillRect(1520,1910,100,100)
function ficha(mat){
 if(mat.plain!=null)return [1569,1959,1,1]
 if(cache.has(mat))return cache.get(mat)
 const {w,h,d}=mat.levels[0]
 const tipo=w+'x'+h
 const [x,y,columnas,ancho,alto,total]=cajones[tipo]
 const i=cant[tipo]||0
 if(i>=total)throw Error('Sin espacio en '+tipo)
 cant[tipo]=i+1
 const a=x+(i%columnas)*ancho,b=y+Math.floor(i/columnas)*alto
 const c=createCanvas(w,h)
 c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(d.buffer),w,h),0,0)
 // Repetir los texeles extremos para que los niveles reducidos no sangren
 // sobre las zonas transparentes del atlas.
 g.drawImage(c,a,b)
 for(const dx of [-1,0,1])for(const dy of [-1,0,1]){
  if(!dx&&!dy)continue
  g.drawImage(c,dx>0?w-1:0,dy>0?h-1:0,dx?1:w,dy?1:h,
   a+(dx>0?w:dx<0?-8:0),b+(dy>0?h:dy<0?-8:0),dx?8:w,dy?8:h)
 }
 const m=[a,b,w,h]
 cache.set(mat,m)
 return m
}
const restar=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]]
const cruz=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d]
function emitir(q,lista){
 const posiciones=[],uv=[],tintas=[],piezas=[]
 let tirada=0
 for(const {verts,mat,flags} of web.dibujar(q)){
  const [a,b,w,h]=ficha(mat)
  const c=mat.plain??0xffffffff
  const n=cruz(restar(verts[1],verts[0]),restar(verts[2],verts[0]))
  const L=Math.hypot(...n)||1
  const papel=w===480
  if(papel)tirada++
  const luz=(papel?.932:.768)+.212*Math.abs(n[0]*.49+n[1]*.75+n[2]*.42)/L
  for(const [x,y,z,u,v] of verts){
   posiciones.push(x-q.x,y-.14,z-q.z)
   uv.push((a+.5+(w-1)*(flags?0:u))/W,(b+.5+(h-1)*(flags?0:v))/H)
   tintas.push((c&255)/255*luz,(c>>>8&255)/255*luz,(c>>>16&255)/255*luz,1)
   piezas.push(flags?u:papel?1:0,flags?2+v:mat.alpha?1:0)
  }
 }
 // Plano, contorno y trama del solado mantienen sus coordenadas originales.
 const cab=Buffer.alloc(12)
 cab.writeFloatLE(q.x-2451,0)
 cab.writeFloatLE(q.z-1867,4)
 cab.writeUInt32LE(posiciones.length/3,8)
 lista.push(cab)
 for(const serie of [posiciones,uv,tintas,piezas]) lista.push(Buffer.from(Float32Array.from(serie).buffer))
 return tirada
}
async function principal(){
 fs.mkdirSync(dir,{recursive:true})
 for(const k of [0,2,3])web.pictures['aviso-'+k]=await loadImage(path.join(dist,'assets/aviso-'+k+'.webp'))
 const lista=[]
 const tiradas=web.solaresBA.map(q=>emitir(q,lista))
 if(tiradas.some(n=>n<4)||cant['480x640']!==16)throw Error('Tirada incompleta')
 fs.writeFileSync(path.join(dir,'cercos.bin'),Buffer.concat(lista))
 fs.writeFileSync(path.join(dir,'chapas.webp'),atlas.toBuffer('image/webp',96))
 console.log('Baldíos',tiradas.length,'bastidores',tiradas.reduce((a,b)=>a+b),'modelos de afiche',cant['480x640'])
}
principal().catch(e=>{console.error(e);process.exitCode=1})
