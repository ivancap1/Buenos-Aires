'use strict'
// Genera las ópticas y los cristales a partir de los dibujos de la web v32.
// node puente/alumbrado.cjs /ruta/a/dist
const fs=require('node:fs'), path=require('node:path')
const {createCanvas}=require('@napi-rs/canvas')
const fuente=nombre=>fs.readFileSync(path.resolve(process.argv[2],nombre),'utf8')
const recortar=(s,a,b)=>s.slice(s.indexOf(a),s.indexOf(b,s.indexOf(a)))
const semaforos=recortar(fuente("mobiliario3d.js"),'function opticasSemaforo()', '// El brazo apunta')
const vidrio=recortar(fuente("farol-porteno.js"),'function cristal()', '// Barra de sección')
const tela=(w,h)=>createCanvas(w,h).getContext('2d')
const [estados,luna]=Function('surface','texture','PI','const texturaSemaforo={};let vitral;'+semaforos+vidrio+';return [opticasSemaforo(),cristal()]')(tela,el=>el,Math.PI)
const g=tela(640,624)
g.fillStyle='#11161b';g.fillRect(0,0,640,624)
for(const [i,n] of ['rojo','rojoAmarillo','verde','amarillo'].entries())g.drawImage(estados[n],8+160*i,8)
for(const [i,n] of ['cruzar','detenerse','apagado'].entries())g.drawImage(estados[n],8+160*i,416)
g.drawImage(luna,500,416)
const dir=path.resolve(__dirname,'../GodotBollini/datos/alumbrado')
fs.mkdirSync(dir,{recursive:true})
fs.writeFileSync(path.join(dir,'opticas.png'),g.canvas.toBuffer("image/png"))
