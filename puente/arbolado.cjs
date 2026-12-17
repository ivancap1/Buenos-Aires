'use strict'
// Desde la raíz del juego web, con Node 20+ y @napi-rs/canvas.
// Exporta el arbolado y la vegetación del centro para Godot a la ruta indicada en el primer argumento.
const fs=require('node:fs')
const {createCanvas,Image,ImageData}=require('@napi-rs/canvas')
const AsyncFunction=Object.getPrototypeOf(async function(){}).constructor

async function recorrido(){
 const datos=nombre=>JSON.parse(fs.readFileSync('mapa/'+nombre+'.json','utf8'))
 BA=datos('buenos-aires')
 OS=datos('osm')
 garden=datos('parques')
 playTags=datos('plazas')
 redKioscos.instalar(datos('kioscos'))
 indexCity()
 indexParks()
 createLookup()
 minutes=850
 setSun()
 await datosDeCalle()
 await cargarFirmamento()
 if(!tex.celeste)throw Error('Falta la textura del cielo')
 ambiente.iniciar()
 ambiente.ubicar()
 ready=true
 atlasOpen=false
 minutes=910
 setSun()


 streetPosition({name:'La Dama de Bollini'})
 const origin=[localX,altura(localX,localZ),localZ]
 generar(base,faces,arbolUrbano,canteroPorteño,sueloBarrio.canteros,origin,altura)
}
async function ejecutar(){
 const base=require('path').resolve(process.argv[2])
 fs.mkdirSync(base,{recursive:true})
 process.chdir('dist')
 const view=createCanvas(16,16),plan=createCanvas(80,80)
 const stubs={setAttribute(){},children:[],dataset:{},style:{},classList:{add(){},remove(){},toggle(){}},querySelector(){return {style:{}}}}
 const env={
   base,generar,require,fs,ImageData,Image,location:{hash:'#sol'},window:{},matchMedia:()=>({matches:false}),
   innerWidth:1440,innerHeight:900,devicePixelRatio:1,
   fetch:async path=>new Response(await fs.promises.readFile(path)),
   document:{
     addEventListener(){},getElementById:id=>id==='view'?view:id==='plan'?plan:stubs,
     createElement:()=>createCanvas(1,1),querySelectorAll:()=>[]
   }
 }
 // Conservar el orden de carga y las funciones que usa el juego. Omitir el arranque del menú.
 const html=fs.readFileSync('index.html','utf8')
 const scripts=Array.from(html.matchAll(/<script src="([^"]+\.js)"/g),([,file])=>
   fs.readFileSync(file,'utf8')
     .replace('return {iniciar,arbol,vecinos,dibujar,orientar}','return {canteros,iniciar,arbol,vecinos,dibujar,orientar}')
     .replace('shaft(path,hi?6:3','shaft(path,hi?11:5')
     .replace('shaft([pivot,bend,tip],4','shaft([pivot,bend,tip],6').split('begin().catch(err=>')[0])
 scripts.push('await ('+recorrido.toString()+')()')
 await new AsyncFunction(...Object.keys(env),scripts.join('\n'))(...Object.values(env))
}
ejecutar().catch(e=>{console.error(e);process.exitCode=1})

// Recuperar las texturas y las horquetas desde la misma versión de la web.
// Las superficies se guardan una sola vez. La partida solo instancia el modelo.
function generar(base,faces,arbol,cantero,canteros,origen,altura){
 const modelos=[],materiales=new Map(),vistos=new Set()
 const musgo={plain:0xff24669b},ocre={plain:0xff315f85},seca={plain:0xff2b5470}
 const haz=[{plain:0xff385e52},{plain:0xff457867},{plain:0xff416b58}]
 const enves=[{plain:0xff2d463e},{plain:0xff33534d},{plain:0xff244133}]
 const [ox,oy,oz]=origen
 function caras(fn){
   const i=faces.length;fn();return faces.splice(i)
 }
 // Hojas dobladas y puntas pardas en la tierra, sin planos transparentes.
 function hojarasca(p,n=15){
   let semilla=Math.round(p.x*73+p.z*993)
   const r=()=>((semilla=Math.imul(semilla,1664525)+1013904223)>>>0)/4294967296
   for(let k=0;k<n;k++){
     const a=r()*6.283,c=Math.cos(a)*(.025+.04*r()),s=Math.sin(a)*(.025+.04*r())
     const i=p.largo*(r()-.5)*.89,j=p.ancho*(r()-.5)*.91
     const x=p.x+i*p.dx+j*p.dz,z=p.z+i*p.dz-j*p.dx
     const y=p.base+.006+.021*Math.max(0,(1-4*(i/p.largo)**2)*(1-4*(j/p.ancho)**2))
     const mat=[musgo,ocre,seca][k%3]
     const A=[x-c,y,z-s,0,0],B=[x-s*.44,y+.009,z+c*.44,1,0]
     const C=[x+c,y+.002,z+s,1,1],D=[x+s*.44,y+.005,z-c*.44,0,1]
     faces.push({mat,verts:[A,B,C,D]})
   }
   // Brotes de llantén en la junta del cantero. Dos caras por hoja
   // con una nervadura central y envés más oscuro.
   const brotes=1+Math.floor(r()*2)
   for(let b=0;b<brotes;b++){
     const borde=b?-.32:.33
     const i=p.largo*borde,j=p.ancho*(r()-.5)*.57
     const x=p.x+i*p.dx+j*p.dz,z=p.z+i*p.dz-j*p.dx
     const y=p.base+.006
     for(let k=0;k<7;k++){
       const a=r()+k*2.39996,l=.043+.087*r(),h=.052+.095*r(),w=.008+.011*r()
       const c=Math.cos(a),s=Math.sin(a)
       const punto=(q,t,e)=>[x+c*l*q-s*t*w,y+h*e,z+s*l*q+c*t*w,q,t>0?1:0]
       const A=punto(0,0,-.08),C=punto(1,0,.77),B=punto(.52,0,.86)
       const D=punto(.54,-1,.74),E=punto(.54,1,.75)
       faces.push({mat:haz[k%3],verts:[A,D,C,B]},{mat:enves[k%3],verts:[A,B,C,E]})
     }
   }
 }
 function modelo(fs,x,y,z){
   const puntos=[]
   let racimo=0
   for(const {mat,verts} of fs){
     if(!materiales.has(mat)){
       const {w=12,h=12,d}=mat.levels?.[0]||{}
       materiales.set(mat,{w,h,d,color:mat.plain})
     }
     const item=materiales.get(mat)
     // El recorte de distancia conserva todas las ramas, las placas de tierra,
     // los bordes del cantero y dos racimos exteriores por rama.
     const brote=mat.w===144&&mat.alpha
     const copa=mat.w===416
     const hd=copa?racimo++%5>1:(brote||mat.w===160||mat.plain!==undefined&&mat.plain>0)
     const viento=brote||copa?1:0
     for(const [u,v,t,i,j] of verts){
       puntos.push({x:u-x,y:v-y,z:t-z,i,j,item,hojas:viento,hd})
     }
   }
   modelos.push(puntos)
 }
 const especies=new Set()
 // Ocho combinaciones fijas, con las cinco tierras y cuatro especies de vereda.
 for(let k=1;k<240&&modelos.length<8;k++){
   const x=k*7,z=k*11
   const p={x,z,base:.008,h:9,d:0,dx:1,dz:0,r:.216,ancho:1.2,largo:1.78,raices:true}
   const suelo=caras(()=>{cantero(p);hojarasca(p)})
   const copa=caras(()=>arbol(x,z,9.0,2))
   const silueta=copa.find(f=>f.mat.w===416)
   if(!silueta)continue
   if(especies.has(silueta.mat)&&vistos.has(suelo[0].mat)&&
      (especies.size<4||vistos.size<5))continue
   especies.add(silueta.mat);vistos.add(suelo[0].mat)
   for(const cara of copa)for(const v of cara.verts)v[1]-=.14
   modelo([...suelo,...copa],x,0,z)
 }
 console.log('Modelos, especies y suelos',modelos.length,especies.size,vistos.size)
 // El pasaje ya tiene troncos, raíces y bordes. Añadir material vegetal
 // y esquirlas finas, también a los ejemplares sin brotes del nivel lejano.
 const detalle=[]
 for(const p of canteros){
   if(Math.max(Math.abs(p.x-ox),Math.abs(p.z-oz))>65)continue
   const q={...p,base:p.base+.003,d:0}
   const brotes=caras(()=>cantero({...q,dx:-q.dx,dz:-q.dz,largo:q.largo*.89,ancho:q.ancho*.93,raices:false}))
   const grupo=[...brotes.filter(f=>f.mat.w===144&&f.mat.alpha),...brotes.slice(-15),...caras(()=>hojarasca(q,25))]
   // Los puntos de una hoja pueden estar compartidos por haz y envés.
   const vertices=new Set(grupo.flatMap(t=>t.verts))
   for(const v of vertices)v[1]+=p.plataforma??altura(v[0],v[2])
   detalle.push(...grupo)
 }
 console.log('Detalle Bollini',detalle.length)
 modelo(detalle,ox,oy,oz)
 const ancho=2048,pad=8,filas=[]
 let alto=0
 for(const it of [...materiales.values()].sort((a,b)=>b.h-a.h||b.w-a.w)){
   const w=it.w+pad*2,h=it.h+pad*2
   let fila=filas.find(f=>f.x+w<=ancho&&f.h>=h)
   if(!fila){fila={x:0,y:alto,h};alto+=h;filas.push(fila)}
   it.u=fila.x+pad;it.v=fila.y+pad;fila.x+=w
 }
 const canvas=createCanvas(ancho,alto),ctx=canvas.getContext('2d')
 for(const {w,h,d,u,v,color} of materiales.values()){
   if(!d){ctx.fillStyle='rgb('+(color&255)+','+(color>>>8&255)+','+(color>>>16&255)+')';ctx.fillRect(u-pad,v-pad,w+pad*2,h+pad*2);continue}
   const c=createCanvas(w,h)
   c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(d.buffer,d.byteOffset,d.byteLength),w,h),0,0)
   ctx.drawImage(c,u,v)
   for(const lado of [0,1]){
     ctx.drawImage(c,lado*(w-1),0,1,h,lado?u+w:u-pad,v,pad,h)
     ctx.drawImage(c,0,lado*(h-1),w,1,u,lado?v+h:v-pad,w,pad)
   }
 }
 fs.writeFileSync(base+'/especies.webp',canvas.toBuffer('image/webp',96))
 const file=fs.openSync(base+'/modelos.bin','w')
 const write=a=>fs.writeSync(file,Buffer.from(a.buffer))
 write(Int32Array.of(modelos.length-1))
 for(const puntos of modelos){
   const pos=[],uv=[],tipo=[]
   for(const {x,y,z,i,j,item:t,hojas,hd} of puntos){
     pos.push(x,y,z)
     uv.push((t.u+.5+i*(t.w-1))/ancho,(t.v+.5+j*(t.h-1))/alto)
     tipo.push(hojas,(t.w===416?1:0)+(hd?2:0))
   }
   if(!puntos.length||![...pos,...uv].every(Number.isFinite))throw Error('Modelo inválido')
   write(Int32Array.of(puntos.length))
   for(const c of [pos,uv,tipo])write(Float32Array.from(c))
 }
 fs.closeSync(file)
 console.log('Atlas',ancho,alto,'Caras',modelos.map(m=>m.length/4))
}
