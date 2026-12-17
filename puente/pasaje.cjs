'use strict'
// node pasaje.cjs carpeta_de_pavimento destino/datos/pasaje
const fs=require('node:fs'), path=require('node:path')
const {createCanvas,ImageData}=require('@napi-rs/canvas')
const [, ,src,dir]=process.argv
const leer=n=>fs.readFileSync(path.join(src,n))
fs.mkdirSync(dir,{recursive:true})
const guardar=(n,d)=>fs.writeFileSync(path.join(dir,n),d)
const {luces,GRID,PPM}=JSON.parse(leer('puntos.json'))
const dia=leer('luz.raw'), noche=leer('noche.raw'), suelo=leer('suelo.raw')
const n=144*PPM,m=(GRID-n)/2, atlas=Buffer.alloc(4*n*n)
const vanos=luces.filter(l=>l[5]>.3&&Math.abs(l[0])<76&&Math.abs(l[2])<76)
for(let y=0;y<n;y++)for(let x=0;x<n;x++){
 const i=4*((y+m)*GRID+x+m),j=4*(y*n+x)
 atlas[j]=suelo[i];atlas[j+1]=suelo[i+3]===255?0:suelo[i+3]
 atlas[j+2]=dia[i];atlas[j+3]=noche[i+1]
}
guardar('planta.bin',atlas)
// Cada texel lleva el vector a su luminaria dominante. La reflexión usa una sola muestra.
const r=n/2, brillo=Buffer.alloc(4*r*r)
for(let y=0;y<r;y++)for(let x=0;x<r;x++){
 const i=(y*r+x)*4
 let max=0,segundo=0,radio=0
 for(const l of vanos){
  const dx=l[0]-(x+.5)*.5+72, dz=l[2]-(y+.5)*.5+72
  const d=dx*dx+dz*dz, b=l[5]/(3+d)
  if(d>144)continue
  if(b<max){segundo=Math.max(segundo,b);continue}
  segundo=max;max=b;radio=d;brillo[i]=Math.round(dx*10+128);brillo[i+1]=Math.round(dz*10+128)
  brillo[i+2]=Math.min(255,Math.round((l[1]-l[3])*28));brillo[i+3]=Math.min(255,Math.round(225*l[5]))
 }
 // Atenuar la zona donde la luminaria cambia para evitar saltos de brillo.
 if(max>0) brillo[i+3]=Math.round(brillo[i+3]*Math.min(1,(1-segundo/max)*1.8,(144-radio)/74))
}
guardar('reflejos.bin',brillo)
guardar('luminarias.json',JSON.stringify({luces:vanos},(k,v)=>typeof v==='number'?+v.toFixed(5):v))
const piedra=leer('piedra.raw'), lado=Math.sqrt(piedra.length/4)
const c=createCanvas(lado,lado)
c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(piedra),lado,lado),0,0)
guardar('adoquines.webp',c.toBuffer('image/webp',95))
