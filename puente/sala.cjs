'use strict'
// node puente/sala.cjs <carpeta-de-datos> [dist-web]
// Las coordenadas de sala.json son las del croquis de la v32, con el frente en z=0.
const fs=require('node:fs')
const path=require('node:path')
const {createCanvas,Image,ImageData}=require('@napi-rs/canvas')
const AsyncFunction=Object.getPrototypeOf(async function(){}).constructor

async function interior(){
  await cargarSala()
  const salon=construirSala()
  // La generación local conserva a Lionel en la malla. Fijar la misma
  // postura de escritura que se muestra al entrar en la versión web.
  const moviles=salon.moviles||salon.faces.filter(p=>p.gesto)
  if(moviles.length)posarLionel(moviles,0,0,0)
  const piezas=salon.moviles?[...salon.faces,...salon.moviles]:salon.faces
  if(!piezas.length||!piezas.every(p=>p.mat&&p.luz&&p.verts.every(v=>v.every(Number.isFinite))))throw Error('Geometría de sala inválida')
  const paso=.025,ancho=440,alto=800,limites=[-3,-20,8,0]
  const mascara=Buffer.alloc(ancho*alto)
  for(let j=0;j<alto;j++){
    const z=limites[1]+(j+.5)*paso
    for(let i=0;i<ancho;i++)mascara[j*ancho+i]=libreBar(limites[0]+(i+.5)*paso,z)?0:1
  }
  const vistas=vistasDama.map(q=>({nombre:q.name,pos:q.pos}))
  const ficha={inicio:vistas[0].pos,barra:vistas[2].pos,patio:vistas[7].pos,vistas,limites,paso,ancho,alto,obstaculos}
  // Verificar que el zaguán, la barra, el patio y la cocina se comuniquen.
  const indice=([x,z])=>floor((x-limites[0])/paso)+ancho*floor((z-limites[1])/paso)
  const cola=[indice(ficha.inicio)],visitado=Uint8Array.from(mascara)
  if(visitado[cola[0]])throw Error('La entrada quedó bloqueada')
  visitado[cola[0]]=2
  for(let n=0;n<cola.length;n++){
    const c=cola[n]
    for(const k of [c-1,c+1,c-ancho,c+ancho])if(visitado[k]===0){visitado[k]=2;cola.push(k)}
  }
  for(const i of [2,7,8])if(visitado[indice(vistas[i].pos)]!==2)throw Error('Sin acceso a '+vistas[i].nombre)
  await exportarCaras({base,faces:piezas,lamps:salon.lamps,origin:[0,0,0],sala:true})
  fs.writeFileSync(path.join(base,'interior.bin'),mascara)
  fs.writeFileSync(path.join(base,'sala.json'),JSON.stringify(ficha))
  console.log('La Dama ·',piezas.length,'caras ·',moviles.length,'piezas en la pose de Lionel ·',salon.lamps.length,'luces ·',cola.length,'celdas transitables conectadas')
}

async function ejecutar(){
  if(!process.argv[2])throw Error('Falta la carpeta de destino')
  const base=path.resolve(process.argv[2])
  const dist=process.argv[3]||path.resolve('dist')
  const exportarCaras=require('./caras.cjs')
  fs.mkdirSync(base,{recursive:true})
  process.chdir(dist)
  const view=createCanvas(16,16),plan=createCanvas(80,80)
  const stubs={setAttribute(){},children:[],dataset:{},style:{},classList:{add(){},remove(){},toggle(){}},querySelector(){return {style:{}}}}
  const env={
    fs,path,base,exportarCaras,Buffer,ImageData,Image,location:{hash:'#barra'},window:{},matchMedia:()=>({matches:false}),
    innerWidth:1440,innerHeight:900,devicePixelRatio:1,
    document:{
      addEventListener(){},getElementById:id=>id==='view'?view:id==='plan'?plan:stubs,
      createElement:()=>createCanvas(1,1),querySelectorAll:()=>[]
    }
  }
  const html=fs.readFileSync('index.html','utf8')
  const scripts=Array.from(html.matchAll(/<script src="([^"]+\.js)"/g),([,file])=>
    fs.readFileSync(file,'utf8').split('begin().catch(err=>')[0])
  scripts.push('await ('+interior.toString()+')()')
  await new AsyncFunction(...Object.keys(env),scripts.join('\n'))(...Object.values(env))
}
ejecutar().catch(e=>{console.error(e);process.exitCode=1})
