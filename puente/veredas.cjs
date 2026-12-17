/* Node + @napi-rs/canvas. Usar con la carpeta dist que se empleó en ciudad.py. */
const fs=require('node:fs'),path=require('node:path')
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const dist=process.argv[2], out=path.resolve(__dirname,'../GodotBollini/datos/veredas')
const surface=(w,h)=>createCanvas(w,h).getContext('2d')
const leer=f=>fs.readFileSync(path.join(dist,f+'.js'),'utf8')
fs.mkdirSync(out,{recursive:true})
const guardar=(nombre,c,calidad=95)=>fs.writeFileSync(path.join(out,nombre+'.webp'),c.toBuffer("image/webp",calidad))
async function preparar(){
 const pictures={'asfalto-porteno':await loadImage(path.join(dist,'assets/asfalto-porteno.webp'))}
 const texture=canvas=>({data:canvas.toBuffer('image/webp',94),levels:[]})
 const tex={}
 new Function('min','max','tex','surface','texture','pictures',leer('suelos')+'\nmaterialesSuelo()')(Math.min,Math.max,tex,surface,texture,pictures)
 for(const [nombre,{data}] of Object.entries(tex))fs.writeFileSync(path.join(out,nombre+'.webp'),data)
}
preparar()
// Recortar las mallas originales junto con sus UV. Comprimir el relieve
// de las rampas para encastrar el borde en el plano continuo de Godot.
function modelos(){
 const faces=[],modelos=[],tex={calle:{},baldosa:{}},rgb=(r,g,b)=>r|g<<8|b<<16|0xff000000
 function face(a,b,c,d,m,[u,v,s,t]=[0,0,1,1]){
   faces.push({verts:[[...a,u,v],[...b,s,v],[...c,s,t],[...d,u,t]],m})
 }
 const base={tex,faces,face,surface,texture:(c,f,alpha)=>({canvas:c,alpha}),rgb,cell:()=>0,surfaceMap:[0],step:-.011,
  tint:(c,k)=>rgb((c&255)*k,((c>>8)&255)*k,((c>>16)&255)*k),
  altura:()=>0,clamp:(n,a,b)=>Math.min(b,Math.max(a,n))}
 const codigo=leer('vados').replaceAll('r+lado*.45','r+lado*.30')
  .replace('P(r,largo,H),kit.gris)','P(r,largo,H),pendiente,[.02,.0,.16,.99])')+'\n;'+leer('roturas')+'\n;'+leer('baches').replace('return generar','kit=materiales();return dibujar')
 const [vado,rotura,bache]=new Function(...Object.keys(base),'const {min,max,sin,cos,abs,ceil,floor,PI,hypot}=Math;\n'+codigo+'\nreturn [dibujarVado,roturaDeVereda,bachesDeBarrio]')(...Object.values(base))
 const kit={gris:rgb(134,129,118),losa:[tex.baldosa]}
 let seed=2748
 const azar=()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
 for(let i=0;i<28;i++){
  const x=i*2.1734,s={x,z:0,dx:1,dz:0,ancho:1.44,fondo:1.94,tipo:0}
  let cx=x,cz=0
  if(i<8){
   vado(s,kit,15)
   const y=.15,w=s.ancho,f=s.fondo
   for(const lado of [-1,1]){
    const a=x+w*lado,b=a+.3*lado
    face([a,y,-f],[a,0,-f],[a,0,-1.39],[a,y,-1.39],kit.gris)
    face([b,y,-1.39],[b,0,-1.39],[b,0,0],[b,y,0],kit.gris)
    face([b,y,-1.39],[b,0,-1.39],[a,0,-1.39],[a,y,-1.39],kit.gris)
   }
   face([x-w,y,-f],[x+w,y,-f],[x+w,0,-f],[x-w,0,-f],kit.gris)
  }else if(i<20){
   const p=rotura({...s,ancho:.4,fondo:1.27},kit,15)
   cx=p.x;cz=p.z+(p.ancho<.6?.2:0)
  }else{
   const radios=Array.from({length:16},()=>.72+.28*azar())
   bache({x,z:0,w:.33+.23*azar(),d:.18+.13*azar(),depth:.04,radios,dx:1,dz:0},14,azar)
  }
  const caras=faces.splice(0).filter(f=>f.m!==tex.calle&&!f.m.alpha)
  for(const f of caras)for(const v of f.verts){
    v[0]-=cx;v[2]-=cz
    if(i<8)v[1]=v[1]*.46
    if(i>=20&&v[1]<0)v[1]=.003+(v[1]+.04)*.25
    if(f.m===tex.baldosa){v[3]*=.625;v[4]*=.5}
  }
  modelos.push(caras)
 }
 const atlas=surface(2048,2048),planos=[...new Set(modelos.flat().map(f=>f.m).filter(m=>m.canvas))]
 atlas.fillStyle='#77736c';atlas.fillRect(0,0,2048,2048)
 let x=0,y=0,h=0
 for(const m of planos.sort((a,b)=>b.canvas.height-a.canvas.height)){
  const ancho=m.canvas.width,k=m.canvas.height
  m.veces=ancho===480?2:ancho===224?5:1
  const w=ancho*m.veces
  if(x+w+12>2048){x=0;y+=h;h=0}
  if(y+k+12>2048)throw Error('Atlas lleno')
  for(let i=0;i<m.veces;i++)atlas.drawImage(m.canvas,x+6+ancho*i,y+6)
  m.rect=[x+7,y+7,w-2,k-2]
  x+=w+12;h=Math.max(h,k+12)
 }
 guardar('relieves',atlas.canvas,94)
 const salida=[]
 for(const caras of modelos){
  salida.push(caras.length)
  for(const {verts,m} of caras)for(const [x,y,z,u,v] of verts){
   const a=m.rect
   const t=a?[(a[0]+Math.min(1,Math.max(0,u/m.veces))*a[2])/2048,(a[1]+Math.min(1,Math.max(0,v))*a[3])/2048,0]:m===tex.baldosa?[u,v,1]:[(m&65535),(m>>>16)&255,2]
   salida.push(x,y,z,...t)
  }
 }
 if(!salida.every(Number.isFinite))throw Error('Datos de malla inválidos')
 fs.writeFileSync(path.join(out,'relieves.bin'),Buffer.from(new Float32Array(salida).buffer))
}
modelos()
