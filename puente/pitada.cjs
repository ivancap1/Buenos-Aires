'use strict'
// Reutiliza las curvas y texturas de la mano original y las convierte en
// capas independientes para el compositor de Godot. Ejecutar con Node 20+.
// node puente/pitada.cjs /ruta/al/dist/de/la/web
const fs = require('node:fs')
const path = require('node:path')
const {createCanvas, Path2D} = require('@napi-rs/canvas')
const destino = path.join(__dirname, '../GodotBollini/datos/pitada')
const texto = fs.readFileSync(path.join(process.argv[2], 'pitada.js'), 'utf8')
const inicio = texto.indexOf('const {sin,cos,PI')
const fin = texto.indexOf('function pintar(capa)')
if(inicio < 0 || fin < inicio)throw new Error('Se requiere el dibujo original de la versión web 32')
let programa = texto.slice(inicio,fin)
   .replace('const c=document.createElement(\'canvas\')','const c=createCanvas(w,h)')
   .replace('h,r=1.45','h,r=3.25')
   .replace('503,1.18','503,3')
   .replace('516,.76','516,1.75')
   .replace('305,2)','305,5)')
   .replace('46,2)','46,5)')
   .replace('g=tela(156,156)','g=tela(468,468);g.scale(3,3)')
   .replace('g.fillStyle=g.createPattern(grano,\'repeat\');g.fillRect(x,y,w,h)',
     'g.globalAlpha=.57;g.resetTransform();g.fillStyle=g.createPattern(grano,"repeat");g.fillRect(0,0,g.canvas.width,g.canvas.height);g.setTransform(r,0,0,r,-x*r,-y*r);g.globalAlpha=1')
// Las manchas se tiñen en tiempo real según la apertura del índice,
// la luz del lugar y el calor de la brasa.
programa+='\nconst capas=construir();g=tela(256,256);mancha(128,128,127,127,"#ffffffff");capas.halo=g.canvas;return capas;'
const objetos = new Function('createCanvas','Path2D',programa)(createCanvas,Path2D)
fs.mkdirSync(destino,{recursive:true})
for(const [id,valor] of Object.entries(objetos)){
   const imagen=valor.c||valor
   const b=imagen.toBuffer('image/webp',id==='ceniza'||id==='papel'?99:95)
   fs.writeFileSync(path.join(destino,id+'.webp'),b)
   console.log(id,imagen.width,imagen.height,b.length)
}
