// node puente/portales.cjs /ruta/al/dist/de/v32
// Extrae la malla de cada puerta y de su zaguán ya ensamblado en la versión web.
'use strict'
const path=require('node:path'), fs=require('node:fs')
const {createCanvas,loadImage,ImageData}=require('@napi-rs/canvas')
const dist=path.resolve(process.argv[2]), salida=path.join(__dirname,'../GodotBollini/datos/portales')
fs.mkdirSync(salida,{recursive:true})
const leer=nombre=>fs.readFileSync(path.join(dist,nombre+'.js'),'utf8')
const {faces,pictures,zaguanes,face,rgb,tint,tex,texture}=new Function('OffscreenCanvas',
 leer('render').split('function camera(')[0]+
 '\nconst step=.14,iron=rgb(39,38,36);\n'+leer('puertas')+'\n'+leer('zaguanes')+
 '\nreturn {faces,pictures,zaguanes,face,rgb,tint,tex,texture}')(function(w,h){return createCanvas(w,h)})
const pared=[[194,185,164],[177,153,133],[211,197,174],[199,184,153],[137,183,188]]
const profundidad=[.154,.25,.189,.174,.161]
const atlas=createCanvas(2048,2048), g=atlas.getContext('2d')
g.fillStyle='#968b7b';g.fillRect(0,0,2048,2048)
g.fillStyle='#ffffff';g.fillRect(1740,1800,200,200)
const espacios=new Map()
function registro(m,i){
 if(m.plain!==undefined)return [1810,1890,1,1]
 if(m===tex.casas)return [8,1230,1474,490]
 const {w,h,d}=m.levels[0]
 if(!espacios.has(d)){
  let area
  if(w===480&&h===64) area=[8,1760,w,h]
  else if(w===256&&h===64)area=[520,1760,w,h]
  else if(w===384&&h===512)area=[8+i*401,684,w,h]
  else area=[[8,8],[414,8],[914,8],[1322,8],[1518,1210]][i].concat([w,h])
  const [x,y]=area
  if(x+w>2048||y+h>2048)throw Error('Superposición de texturas')
  g.putImageData(new ImageData(new Uint8ClampedArray(d.buffer),w,h),x,y)
  espacios.set(d,area)
 }
 return espacios.get(d)
}
const mezclar=(a,b,t)=>a.map((v,i)=>v*(1-t)+b[i]*t)
function modelo(id){
 const i=id%5, ancho=id<5?6.8:4.32, alto=3.76
 const t=(profundidad[i]+.042)*.84
 faces.length=0
 const fondo=(u,v)=>[u-ancho*.5,v*.84+t]
 zaguanes.encastrar({fondo,w:ancho,bajo:alto,modelo:i,d:1,semilla:7,numero:1111})
 // Los costados retornan hasta el muro. El vidrio queda por delante de la
 // fachada sin tapar el bisel, la banderola ni el zócalo con un plano.
 const a=-ancho*.5,b=-a,c=rgb(...pared[i])
 function bloque(l,r,y,h,u,v,m){
  face([l,h,v],[r,h,v],[r,y,v],[l,y,v],m)
  face([l,h,u],[r,h,u],[r,h,v],[l,h,v],tint(m,1.06))
  face([l,y,u],[r,y,u],[r,y,v],[l,y,v],tint(m,.57))
  for(const x of [l,r])face([x,h,u],[x,h,v],[x,y,v],[x,y,u],tint(m,x===l?.78:.63))
 }
 for(const x of [a,b]){
  face([x,alto,-.025],[x,alto,t],[x,-.1,t],[x,-.1,-.025],tint(c,.61))
  const l=x===a?a:b-.075
  bloque(l,l+.075,.018,alto,-.014,t+.036,tint(c,.84))
  bloque(l,l+.075,.018,.38,t+.032,t+.057,tint(c,.67))
 }
 bloque(a,b,alto-.105,alto,-.01,t+.073,tint(c,.88))
 bloque(a,b,alto-.146,alto-.107,-.007,t+.046,tint(c,.65))
 const pos=[],uv=[],uv2=[],color=[]
 let digito=0
 for(const f of faces){
  const m=f.mat,[x,y,w,h]=registro(m,i)
  const esDigito=w===480&&h===64
  const valor=m.plain??-1
  const tinte=[0,8,16].map(k=>(valor>>>k&255)/255)
  const guardar=(p,baldosa=0)=>{
   const [u,v,z]=p
   pos.push(u,v,z)
   uv.push((x+.5+(w-1)*(p[3]-baldosa-(esDigito?.1:0)))/2048,(y+.5+(h-1)*p[4])/2048)
   uv2.push(esDigito?digito+1:0,m===tex.casas?.295:f.wash??0)
   const sombra=(esDigito?1:(.955+.053*Math.min(1,z/.18)))*(.84+.16*Math.min(1,Math.max(0,v/.42)))
   color.push(...tinte.map(x=>x*sombra),1)
  }
  if(f.flags===1){
   // El revoque repite su trama en el atlas. Separar cada vuelta.
   const [a,b,c,d]=f.verts
   const u=a[3],v=b[3]
   for(let n=Math.floor(u);n<Math.ceil(v);n++){
    const t0=(Math.max(n,u)-u)/(v-u),t1=(Math.min(n+1,v)-u)/(v-u)
    for(const p of [mezclar(a,b,t0),mezclar(a,b,t1),mezclar(d,c,t1),mezclar(d,c,t0)])guardar(p,n)
   }
  }else for(const p of f.verts)guardar(p)
  if(esDigito)digito++
 }
 if(digito!==4||[...pos,...uv,...color].some(v=>!Number.isFinite(v)))throw Error('Portal incompleto')
 return [Buffer.from(Uint32Array.of(pos.length/3).buffer),...[pos,uv,uv2,color].map(arr=>Buffer.from(Float32Array.from(arr).buffer))]
}
async function main(){
 for(let i=0;i<5;i++){
  const nombre='portal-'+i
  pictures[nombre]=await loadImage(path.join(dist,'assets',nombre+'.webp'))
 }
 const foto=await loadImage(path.join(dist,'assets/casas.webp'))
 tex.casas=texture(foto)
 g.drawImage(foto,8,1230,1474,490)
 const modelos=Array.from({length:10},(_,i)=>modelo(i))
 fs.writeFileSync(path.join(salida,'frentes.bin'),Buffer.concat(modelos.flat()))
 fs.writeFileSync(path.join(salida,'portales.webp'),atlas.toBuffer('image/webp',98))
 console.log('Cuadriláteros por frente',modelos.map(v=>v[0].readUInt32LE()/4))
}
main().catch(e=>{console.error(e);process.exitCode=1})
