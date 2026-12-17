'use strict'
// Desde la raíz del juego web, con Node 20+ y @napi-rs/canvas.
// Exporta un sector para Godot a la ruta indicada en el primer argumento.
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
 const posicion=(x,z,yaw,pitch)=>[x-localX,heightOf(x,z)-origin[1],z-localZ,-yaw,pitch]
 const destino=(u,v,yaw,pitch)=>posicion(...fromBar(u,v),yaw,pitch)
 const meta={origin, inicio:posicion(cam.x,cam.z,cam.yaw,cam.pitch),puerta:[BOLL.x-localX,BOLL.z-localZ],
    salida:destino(3.54,-3.38,BOLL.a-1.57,.01),sitios:{}}
 for(const m of recorridosBarrio()){
   if(!m.vistaBarrio||!m.atajo)continue
   const p=streetPose(m)
   if(Math.max(Math.abs(localX-p.ax),Math.abs(localZ-p.az))>51)continue
   meta.sitios[m.atajo.slice(1)]=posicion(p.ax,p.az,p.yaw,p.pitch)
 }
 fs.writeFileSync(base+'/calle.json',JSON.stringify(meta))
 console.log(meta)
 require('./caras.cjs')({base,faces,lamps,origin,sala:false,lightField,GRID,PPM})
 if(!process.env.SIN_SUELO)require('./suelo.cjs')({fs,base,localX,localZ,altura,heightOf,floorCode,isSolid,solids,GRID,PPM,surfaceMap,heightMap,tex,pavement,wetness,lightField,origin,BOLL,wall,rumboBaldosa})
}

async function ejecutar(){
 const base=require('path').resolve(process.argv[2])
 fs.mkdirSync(base,{recursive:true})
 process.chdir('dist')
 const view=createCanvas(16,16),plan=createCanvas(80,80)
 const stubs={setAttribute(){},children:[],dataset:{},style:{},classList:{add(){},remove(){},toggle(){}},querySelector(){return {style:{}}}}
 const env={
   base,require,fs,ImageData,Image,location:{hash:'#sol'},window:{},matchMedia:()=>({matches:false}),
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
   fs.readFileSync(file,'utf8').split('begin().catch(err=>')[0])
 scripts.push('await ('+recorrido.toString()+')()')
 await new AsyncFunction(...Object.keys(env),scripts.join('\n'))(...Object.values(env))
}
ejecutar().catch(e=>{console.error(e);process.exitCode=1})
