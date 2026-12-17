'use strict'
// Regenerar después de la sala. Tomar los pesos antes del primer gesto.
// node puente/lionel.cjs intermedio/lionel.raw RUTA_WEB/dist
const fs=require('node:fs'),path=require('node:path')
const {createCanvas,Image,ImageData}=require('@napi-rs/canvas')
async function extraer(){
  await cargarSala()
  const sala=construirSala()
  const piezas=sala.moviles || sala.faces.filter(p=>p.gesto)
  if (!piezas.length) throw Error('Falta el cantinero')
  const {datos,indices}=posicionesLio.get(piezas)||prepararPosturaLionel(piezas)
  posarLionel(piezas,0,0,0)
  // Identificar las caras por sus cuatro coordenadas ya colocadas en el
  // salón. El orden de las hojas de textura puede cambiar sin afectar el enlace.
  const lineas=[]
  for(let i=0;i<piezas.length;i++){
    for(let v=0;v<4;v++){
      const k=indices[i*4+v]/3*8
      lineas.push(...piezas[i].verts[v].slice(0,3),...datos.subarray(k,k+8))
    }
  }
  if (!lineas.every(Number.isFinite))throw Error('Posición no válida')
  fs.writeFileSync(archivo,Buffer.from(new Float32Array(lineas).buffer))
  console.log('Lionel ·',piezas.length,'caras ·',datos.length/8,'puntos distintos')
}
async function ejecutar(){
  const archivo=path.resolve(process.argv[2])
  fs.mkdirSync(path.dirname(archivo),{recursive:true})
  process.chdir(process.argv[3]||'dist')
  const view=createCanvas(16,16),plan=createCanvas(80,80)
  const stubs={setAttribute(){},children:[],dataset:{},style:{},classList:{add(){},remove(){},toggle(){}},querySelector(){return {style:{}}}}
  const env={
    fs,archivo,Buffer,ImageData,Image,location:{hash:'#barra'},window:{},matchMedia:()=>({matches:false}),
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
