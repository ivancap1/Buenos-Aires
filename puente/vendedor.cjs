'use strict'
// node puente/vendedor.cjs GodotBollini/datos/vendedor RUTA_WEB/dist
// Contraplano 3D con su propia cámara. Se mantienen la profundidad de los
// productos, las texturas independientes de los labios y el pelo y los pesos de voz.
const fs=require('node:fs'),path=require('node:path')
const {createCanvas,Image,ImageData}=require('@napi-rs/canvas')
const {loadImage}=require('@napi-rs/canvas')
async function extraer(){
  pictures.kiosquero=await loadImage('assets/kiosquero.webp')
  modelarKiosquero.animar=true
  modelarKiosco(-18.5145,-13.86)
  const moviles=faces.filter(p=>p.gesto)
  const datos=prepararGestoKiosquero(moviles)
  const parches=new Map()
  for(const p of datos.puntos)for(const v of p.copias)parches.set(v,[p.mandibula,p.frunce,p.labio,p.comisura,p.ceja,p.parpado])
  
  const listado=new Set(faces.filter(p=>p.mat.levels).map(p=>p.mat))
  const actor=new Set(faces.filter(p=>p.gesto).map(p=>p.mat))
  const origen=new Map()
  let x=0,y=0,h=0
  const ancho=3072
  for(const m of [...listado].sort((a,b)=>b.h-a.h)){
    const escala=actor.has(m)?1:.8,w=Math.ceil(m.w*escala),alto=Math.ceil(m.h*escala)
    if(x+w+8>ancho){x=0;y+=h;h=0}
    origen.set(m,{x:x+4,y:y+4,w,h:alto})
    x+=w+8
    h=max(h,alto+8)
  }
  const alto=y+h+16
  const atlas=createCanvas(ancho,alto),ctx=atlas.getContext('2d')
  for(const [m,b] of origen){
    const a=m.levels[0],im=createCanvas(a.w,a.h)
    im.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(a.d.buffer,a.d.byteOffset,a.d.byteLength),a.w,a.h),0,0)
    ctx.drawImage(im,b.x,b.y,b.w,b.h)
  }
  ctx.fillStyle='#fff'
  ctx.fillRect(0,alto-16,16,16)
  const xyz=[],uv=[],col=[],labios=[],cejas=[]
  for(const p of faces){
    const mat=origen.get(p.mat),c=p.mat.plain??0xffffff
    for(const v of p.verts){
      xyz.push(v[0]-datos.x0,v[1]-datos.y0,v[2]-datos.z0)
      if(mat)uv.push((mat.x+.5+clamp(v[3],0,1)*(mat.w-1))/ancho,(mat.y+.5+clamp(v[4],0,1)*(mat.h-1))/alto)
      else uv.push(8/ancho,1-8/alto)
      col.push((c&255)/255,(c>>>8&255)/255,(c>>>16&255)/255,p.gesto?1:0)
      const gesto=parches.get(v)||[0,0,0,0,0,0]
      labios.push(...gesto.slice(0,4))
      cejas.push(gesto[4],gesto[5])
    }
  }
  fs.mkdirSync(archivo,{recursive:true})
  fs.writeFileSync(path.join(archivo,'mostrador.webp'),atlas.toBuffer('image/webp',93))
  const raw=[xyz,uv,col,labios,cejas].map(v=>{if(!v.every(Number.isFinite))throw Error('Datos del kiosco no válidos');return Buffer.from(Float32Array.from(v).buffer)})
  fs.writeFileSync(path.join(archivo,'vendedor.bin'),Buffer.concat(raw))
  console.log('Andrés ·',faces.length,'caras ·',moviles.length,'caras móviles ·',ancho,'x',alto)
}
async function ejecutar(){
  const archivo=path.resolve(process.argv[2])
  fs.mkdirSync(path.dirname(archivo),{recursive:true})
  process.chdir(process.argv[3]||'dist')
  const view=createCanvas(16,16),plan=createCanvas(80,80)
  const stubs={setAttribute(){},children:[],dataset:{},style:{},classList:{add(){},remove(){},toggle(){}},querySelector(){return {style:{}}}}
  const env={
    fs,path,createCanvas,archivo,loadImage,Buffer,ImageData,Image,location:{hash:'#barra'},window:{},matchMedia:()=>({matches:false}),
    innerWidth:1440,innerHeight:900,devicePixelRatio:1,
    document:{
      addEventListener(){},getElementById:id=>id==='view'?view:id==='plan'?plan:stubs,
      createElement:()=>createCanvas(1,1),querySelectorAll:()=>[]
    }
  }
  const html=fs.readFileSync('index.html','utf8')
  const scripts=Array.from(html.matchAll(/<script src="([^"]+\.js)"/g),([,file])=>
    fs.readFileSync(file,'utf8').split('begin().catch(err=>')[0])
  scripts.push('await ('+extraer.toString()+')()')
  const AsyncFunction=Object.getPrototypeOf(async function(){}).constructor
  await new AsyncFunction(...Object.keys(env),scripts.join('\n'))(...Object.values(env))
}
ejecutar().catch(e=>{console.error(e);process.exitCode=1})
