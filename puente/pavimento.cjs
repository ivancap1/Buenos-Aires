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
 const volcar=(n,d)=>fs.writeFileSync(base+'/'+n,Buffer.from(d.buffer,d.byteOffset,d.byteLength))
 const info={origin,BOLL,wall,curb,GRID,PPM,lados:{},luces:lamps.map(l=>[l[0]-localX,l[1]-origin[1],l[2]-localZ,heightOf(l[0],l[2])-origin[1],l[3],l[4],l.averia||0,l.schedule||0]).filter(l=>Math.abs(l[0])<90&&Math.abs(l[2])<90),semaforos:[],vidrios:[]}
 for (const p of faces) {
   const puntos=p.verts.map(v=>[v[0]-localX,v[1]-origin[1],v[2]-localZ,v[3],v[4]])
   if(p.mat.semaforo)info.semaforos.push([p.mat.semaforo,puntos])
   if(p.flags===VIDRIO_FAROL)info.vidrios.push(puntos)
 }
 for(const k of ['baldosa','calle','sendero','pasto']){
   const m=tex[k].levels[0]
   info.lados[k]=m.w
   volcar(k+'.raw',m.d)
 }
 info.lados.adoquin=Math.sqrt(pavement.length)
 volcar('piedra.raw',pavement)
 volcar('suelo.raw',surfaceMap)
 volcar('luz.raw',lightField)
 minutes=22*60;setSun();hornearLuces()
 volcar('noche.raw',lightField)
 for(const [k,m] of Object.entries(opticasSemaforo()))volcar(k+'.raw',m.levels[0].d)
 fs.writeFileSync(base+'/puntos.json',JSON.stringify(info))
 console.log(info.lados,'luces',info.luces.length,'semaforos',info.semaforos.length,'vidrios',info.vidrios.length,info.luces.filter(l=>l[6]))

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
