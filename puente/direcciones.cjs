// Uso desde la raíz del proyecto Godot descomprimido · node puente/direcciones.cjs /ruta/a/dist
const fs = require('node:fs'), path=require('node:path')
const read = f => fs.readFileSync(path.resolve(process.argv[2], f),'utf8')
const mapa=JSON.parse(read("mapa/buenos-aires.json")), puestos=JSON.parse(read("mapa/kioscos.json"))
const todas=[], calles=new Map()
function punto(nombre,x,z,a=0,b=0){
 if(!nombre || Math.hypot(x-2463.5,z-1862.7)>1496) return
 const clave=nombre.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g,"")
 todas.push([nombre,clave,+(x-2451).toFixed(3),+(z-1867).toFixed(3),a,b])
}
for(const [nombre,,ancho,,a,b,p,,id] of mapa.roads){
 calles.set(id,nombre)
 const k=2*Math.floor((p.length/2-1)/2)
 if(!nombre||p.length<4)continue
 punto(nombre+(a&&b?" "+Math.min(a,b)+"–"+Math.max(a,b):""),(p[k]+p[k+2])/2,(p[k+1]+p[k+3])/2,Math.min(a,b),Math.max(a,b))
}
for(const [x,z,n] of mapa.poi)punto(n,x,z)
for(const [,x,z,nx,nz,d,,,,,id] of puestos)punto("Kiosco · "+(calles.get(id)||"24 horas"),x+nx*d,z+nz*d)
const lista=(f,n)=>JSON.parse(read(f).split("const "+n+"=")[1].split("\n]")[0]+"\n]")
for(const v of lista('solares.js','solaresBA'))punto("Baldío · "+v.calle,v.x+v.nx*4,v.z+v.nz*4)
for(const v of lista('cuadras.js','cortesDeCalle'))punto("Obra · "+v.nombre,v.x+v.dx*10,v.z+v.dz*10)
fs.writeFileSync(path.join(__dirname,'../GodotBollini/datos/celu/agenda.json'),JSON.stringify(todas))
console.log(todas.length,'puntos de búsqueda')
