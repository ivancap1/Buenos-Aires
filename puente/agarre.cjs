'use strict'
// node puente/agarre.cjs /ruta/al/dist/de/la/web
// Conserva la resolución de las dos manos y compila el arte web de las apps,
// los perfiles originales de agua y el cristal en texturas con transparencia.
const fs = require('node:fs')
const path = require('node:path')
const { createCanvas, loadImage } = require('@napi-rs/canvas')
const sharp = require('sharp')
const origen = process.argv[2]
const destino = path.resolve(__dirname, '../GodotBollini/datos/agarre')
fs.mkdirSync(destino,{recursive:true})
const leer = nombre => fs.readFileSync(path.join(origen,nombre),'utf8')
const guardar = (nombre,c) => fs.writeFileSync(path.join(destino,nombre+'.png'),c.toBuffer('image/png'))

async function preparar(){
  for (const nombre of ['pulso','panuelo']){
    await sharp(path.join(origen,'assets',nombre+'.png'))
      .webp({quality:96,alphaQuality:100,effort:5})
      .toFile(path.join(destino,nombre+'.webp'))
  }
  // Recorte y gradiente del escritorio.
  const postal=createCanvas(760,1540)
  const p=postal.getContext('2d')
  p.beginPath();p.roundRect(0,0,760,1540,94);p.clip()
  p.drawImage(await loadImage(path.join(origen,'assets/obelisco.webp')),0,-8,760,1556)
  const sombra=p.createLinearGradient(0,0,0,1540)
  for (const [t,alfa] of [[0,.18],[.25,0],[.58,0],[.8,.40],[1,.76]]) sombra.addColorStop(t,'rgba(7,12,24,'+alfa+')')
  p.fillStyle=sombra;p.fillRect(0,0,760,1540)
  await sharp(postal.toBuffer('image/png')).webp({quality:92}).toFile(path.join(destino,'postal.webp'))
  const html=leer('index.html').split('id="aplicaciones"')[1].split('</nav>')[0]
  const apps=createCanvas(768,192)
  const a=apps.getContext('2d')
  const colores=[['#f5efe2','#f5efe2'],['#ff9b2d','#fb5408'],['#131519','#131519'],['#f6f6f7','#919eaa']]
  const iconos=[...html.matchAll(/<svg viewBox="0 0 64 64">([\s\S]*?)<\/svg>/g)]
  if(iconos.length!==4) throw Error('Faltan aplicaciones de la versión web 32')
  for(const [i,icono] of iconos.entries()){
    const svg='<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 64 64" fill="none" stroke-linejoin="round" stroke-linecap="round">'+icono[1].replace(/<path id="aguja[HM]"[^>]+\/>/g,'')+'</svg>'
    const img=await loadImage(await sharp(Buffer.from(svg)).png().toBuffer())
    a.save();a.translate(i*192,0);a.beginPath();a.roundRect(1,1,190,190,46);a.clip()
    const g=a.createLinearGradient(62,0,142,192)
    g.addColorStop(0,colores[i][0]);g.addColorStop(1,colores[i][1])
    a.fillStyle=g;a.fillRect(0,0,192,192);a.drawImage(img,0,0);a.restore()
  }
  guardar('iconos',apps)
  const r=createCanvas(912,1848)
  new Function('canvas',leer('rajaduras.js')+'\ndibujarRajaduras(canvas)')(r)
  const g=r.getContext('2d')
  g.globalCompositeOperation='destination-in';g.beginPath();g.roundRect(0,0,912,1848,114);g.fillStyle='#fff';g.fill()
  g.globalCompositeOperation='source-over';g.clip()
  const brillo=g.createLinearGradient(0,0,912,1340)
  for(const [x,color] of [[0,'#badeff33'],[.16,'#bbdaff0a'],[.29,'#b7cfff02'],[.36,'#d6f5ff0e'],[.37,'#e0fcff03'],[.73,'#fff6de00'],[1,'#ffddbf0e']]) brillo.addColorStop(x,color)
  g.fillStyle=brillo;g.fillRect(0,0,912,1848)
  g.lineWidth=11;g.strokeStyle='#090d1438';g.stroke()
  guardar('cristal',r)
  const js=leer('en-mano.js')
  const perla=new Function('createCanvas',js.slice(js.indexOf('function perla('),js.indexOf('function mojar('))
    .replace("document.createElement('canvas')","createCanvas(84,84)")+';return perla')(createCanvas)
  const agua=createCanvas(420,84)
  for(let i=0;i<5;i++) agua.getContext('2d').drawImage(perla(i),84*i,0)
  guardar('agua',agua)
}
preparar().catch(err=>{console.error(err);process.exitCode=1})
