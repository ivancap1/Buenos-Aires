'use strict'
// Convierte el sector ya generado. Cada hoja comparte un atlas y un material.
// El archivo puente se consume una vez desde el editor, jamás durante la partida.
const fs=require('node:fs'),path=require('node:path')
const {createCanvas,ImageData}=require('@napi-rs/canvas')
const {max,min,abs,hypot,ceil}=Math
const clamp=(x,a=0,b=1)=>min(b,max(a,x))
module.exports=function exportar({base,faces,lamps,origin,sala,lightField,GRID,PPM}){
 const id=sala?'interior':'exterior',limite=4096,pad=6
 const [X,Y,Z]=origin, materiales=new Map()
 const carpeta=path.resolve(base,'..','..','intermedio')
 fs.mkdirSync(carpeta,{recursive:true})
 let n=0
 for(const p of faces){
   const dist=max(abs(p.x-X),abs(p.z-Z))-p.r
   if(!sala&&dist>91)continue
   const m=p.mat.plain!==undefined?null:p.mat
   if(!materiales.has(m))materiales.set(m,{m,dist,caras:[],repetir:false})
   const item=materiales.get(m)
   item.dist=min(item.dist,dist)
   if(p.flags===1&&p.verts.some(q=>q[3]<0||q[4]<0||q[3]>1||q[4]>1))item.repetir=true
   item.caras.push(p)
   n++
 }
 const lista=[...materiales.values()]
 for(const it of lista){
   const {w,h}=it.m?.levels?.[0]||{w:8,h:8}
   const mayor=sala?1536:it.dist>52?256:it.dist>28?512:it.dist>14?960:1600
   const factor=min(1,mayor/max(w,h))
   it.w=ceil(w*factor);it.h=ceil(h*factor)
 }
 const hojas=[]
 for(const it of lista.sort((a,b)=>b.h-a.h||b.w-a.w)){
   const margen=it.repetir?0:pad
   const ancho=it.w+2*margen,alto=it.h+2*margen
   let hoja,fila
   if(!it.repetir)for(const h of hojas){
     if(h.repetir)continue
     fila=h.filas.find(f=>f.alto>=alto&&f.x+ancho<=limite)
     if(fila||h.h+alto<=limite){hoja=h;break}
   }
   if(!hoja){hoja={repetir:it.repetir,filas:[],w:0,h:0,items:[]};hojas.push(hoja)}
   if(!fila){fila={alto,x:0,y:hoja.h};hoja.h+=alto;hoja.filas.push(fila)}
   it.x=fila.x+margen;it.y=fila.y+margen
   fila.x+=ancho;hoja.w=max(hoja.w,fila.x);hoja.items.push(it)
 }
 const file=fs.openSync(path.join(carpeta,id+'.geo'),'w')
 const write=v=>fs.writeSync(file,Buffer.from(v.buffer,v.byteOffset,v.byteLength))
 const int=v=>write(Int32Array.of(v))
 int(hojas.length)
 for(const [i,hoja] of hojas.entries()){
   const canvas=createCanvas(hoja.w,hoja.h),ctx=canvas.getContext('2d')
   ctx.imageSmoothingQuality='high'
   const verts=[],uv=[],uv2=[],color=[]
   for(const item of hoja.items){
     const {x,y,w,h,m}=item
     if(m){
       const a=m.levels[0],c=createCanvas(a.w,a.h)
       c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(a.d.buffer,a.d.byteOffset,a.d.byteLength),a.w,a.h),0,0)
       ctx.drawImage(c,0,0,a.w,a.h,x,y,w,h)
       if(!item.repetir){
         for(const s of [0,1]){
           ctx.drawImage(c,s*(a.w-1),0,1,a.h,s?x+w:x-pad,y,pad,h)
           ctx.drawImage(c,0,s*(a.h-1),a.w,1,x,s?y+h:y-pad,w,pad)
         }
       }
     }else{ctx.fillStyle='white';ctx.fillRect(x-pad,y-pad,w+2*pad,h+2*pad)}
     for(const p of item.caras){
       const a=p.mat.plain??0xffffff
       let r=(a&255)/255,g=(a>>>8&255)/255,b=(a>>>16&255)/255
       let foco=0,farol=0
       if(sala){
         r*=p.luz[0]+p.solBar*.31;g*=p.luz[1]+p.solBar*.38;b*=p.luz[2]+p.solBar*.414
       }else{
         const [u,v,t]=p.verts
         const dx=v[0]-u[0],dz=v[2]-u[2],dy=v[1]-u[1]
         const ax=t[0]-u[0],az=t[2]-u[2],ay=t[1]-u[1]
         const nx=dy*az-dz*ay,ny=dz*ax-dx*az,nz=dx*ay-dy*ax
         const ll=hypot(nx,ny,nz)||1
         const luz=clamp((abs(nx*.56+ny*.73+nz*.38))/ll)
         const idx=(clamp(Math.floor((p.z-Z)*PPM+GRID/2),0,GRID-1)*GRID+clamp(Math.floor((p.x-X)*PPM+GRID/2),0,GRID-1))*4
         const sombra=clamp((lightField[idx]/255-.705)*.85,-.29,.15)*clamp((12-p.originalY)/11)
         const f=.83+.27*luz+sombra
         r*=f*(.96+.109*luz);g*=f;b*=f*(1.03-.12*luz)
         foco=m?.emisivo?1:m?.backlit?.74:clamp(p.wash||0)
         farol=clamp((lightField[idx+2]*.91+lightField[idx+1]*.46)/255)*clamp(1.25-p.originalY*.13)
       }
       for(const [a,b,c,s,t] of p.verts){
         verts.push(a-X,b-Y,c-Z)
         uv.push(item.repetir?s:(x+.5+clamp(s)*(w-1))/hoja.w,item.repetir?t:(y+.5+clamp(t)*(h-1))/hoja.h)
         uv2.push(foco,farol)
       }
       for(let j=0;j<4;j++)color.push(clamp(r/2),clamp(g/2),clamp(b/2),1)
     }
   }
   int(verts.length/3)
   for(const canal of [verts,uv,uv2,color]){
      if(!canal.every(Number.isFinite))throw Error('Valor no finito en '+id+' '+i)
      write(Float32Array.from(canal))
   }
   fs.writeFileSync(path.join(base,id+i+'.webp'),canvas.toBuffer('image/webp',92))
 }
 fs.closeSync(file)
 console.log(id,n,'caras en',hojas.length,'materiales',hojas.map(h=>[h.w,h.h]))
}
