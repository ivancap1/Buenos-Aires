'use strict'
// Exportación del mismo sector que usa streamCity. El norte (-Z) está arriba.
// Los vértices del relieve incluyen ambos extremos, las celdas se toman por el centro.
const {join}=require('node:path')
const {createCanvas}=require('@napi-rs/canvas')
const {sin,cos,abs,min,max,floor,PI}=Math
const sat=f=>min(1,max(f,0))

function mezclar(a,b,t){
 const k=(t*256+.5)|0,j=256-k
 return (((a&0xff00ff)*j+(b&0xff00ff)*k)>>>8&0xff00ff)|
        (((a&0xff00)*j+(b&0xff00)*k)>>>8&0xff00)
}
function muestra(m,x,z){
 const {w,d}=m,mask=w-1
 const a=x*w/6.4-.5,b=z*w/6.4-.5
 const i=floor(a),j=floor(b),u=i&mask,v=(i+1)&mask
 const p=(j&mask)*w,q=((j+1)&mask)*w
 return mezclar(mezclar(d[p+u],d[p+v],a-i),mezclar(d[q+u],d[q+v],a-i),b-j)
}

function filtrarPiedra(piedra){
 // Filtrar en bloques de 4x4 antes de reducir los adoquines a 28 o 43 muestras por metro.
 const largo=Math.sqrt(piedra.length),w=largo/4
 const d=new Uint8Array(w*w)
 for(let j=0;j<w;j++)for(let i=0;i<w;i++){
   let suma=0
   for(let v=0;v<4;v++){
     const p=(4*j+v)*largo+i*4
     suma+=(piedra[p]&255)+(piedra[p+1]&255)+(piedra[p+2]&255)+(piedra[p+3]&255)
   }
   d[j*w+i]=(suma+8)>>4
 }
 return {d,w}
}

module.exports=function guardarSuelo({
 fs,base,localX,localZ,heightOf,isSolid,solids,GRID,PPM,surfaceMap,tex,pavement,lightField,origin,
 BOLL={x:2463.5,z:1862.7,a:Math.atan2(82.1,99.1)},wall=4.55,curb=2.65,
 rumboBaldosa=Array.from({length:256},(_,i)=>{const a=i===255?0:PI*i/510;return [cos(a),sin(a)]}),
 resolucion=4096
}){
 const [ox,oy,oz]=origin,n=576,lado=144,x0=ox-72,z0=oz-72
 const alto=Buffer.alloc((n+1)*(n+1)*4),limites=Buffer.alloc(n*n)
 const guardar=(archivo,datos)=>fs.writeFileSync(join(base,archivo),datos)
 for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){
   const x=x0+i*.25,z=z0+j*.25
   // walkSurface ya tiene en cuenta la cota, el cordón, los vados y los baches.
   const y=heightOf(x,z)-oy
   if(!Number.isFinite(y))throw Error('Altura inválida en '+x+', '+z)
   alto.writeFloatLE(y,(j*(n+1)+i)*4)
   if(i<n&&j<n)limites[j*n+i]=isSolid(x+.125,z+.125)?1:0
 }
 guardar('suelo.bin',alto)
 guardar('limites.bin',limites)
 guardar('obstaculos.json',JSON.stringify(solids.map(([x,z,r])=>[x-ox,z-oz,r])
   .filter(([x,z,r])=>abs(x)<=72+r&&abs(z)<=72+r)))

 // Omitir el detalle fino bajo el interior de los edificios. Se conserva una franja
 // de más de un metro en los bordes para zaguanes y locales con vidriera.
 const fondo=new Uint8Array(n*n)
 for(let j=5;j<n-5;j++)for(let i=5;i<n-5;i++){
   let cerrado=true
   for(let q=-5;q<=5&&cerrado;q++)
    for(let p=-5;p<=5;p++)if(!limites[(j+q)*n+i+p]){cerrado=false;break}
   fondo[j*n+i]=+cerrado
 }
 const N=resolucion,paso=lado/N,canvas=createCanvas(N,N),g=canvas.getContext('2d')
 const im=g.createImageData(N,N),out=im.data
 const bc=cos(BOLL.a),bs=sin(BOLL.a)
 const calle=tex.calle.levels[2],baldosa=tex.baldosa.levels[2],pasto=tex.pasto.levels[2],tierra=tex.sendero.levels[2]
 const {w,d}=filtrarPiedra(pavement)
 const luz=lightField
 for(let j=0,a=0;j<N;j++){
   const z=z0+(j+.5)*paso,dz=z-BOLL.z,cz=floor((j+.5)*n/N)*n
   const gz=(z-localZ)*PPM+GRID*.5,fz=gz-.5,lz=floor(fz),v=fz-lz
   for(let i=0;i<N;i++,a+=4){
     out[a+3]=255
     if(fondo[cz+floor((i+.5)*n/N)]){
       out[a]=68;out[a+1]=67;out[a+2]=66;continue
     }
     const x=x0+(i+.5)*paso,dx=x-BOLL.x
     const gx=(x-localX)*PPM+GRID*.5,fx=gx-.5,lx=floor(fx),u=fx-lx
     const k=floor(gz)*GRID+floor(gx),p=4*(lz*GRID+lx),q=p+4*GRID
     let tipo=surfaceMap[k]&255
     // La luz difusa es continua entre las muestras de cada celda de 25 cm.
     const a0=luz[p]+u*(luz[p+4]-luz[p]),a1=luz[q]+u*(luz[q+4]-luz[q])
     const cielo=(a0+(a1-a0)*v)/180,sol=max(0,(cielo-1)*4)
     const s=wall+bc*dx+bs*dz,t=-3.38-bs*dx+bc*dz
     if((tipo===2||tipo===8)&&t> -30.93&&t<62.7&&abs(s)<4.1){
       const eje=1.05*(t<0?sat((-t-24.9)/6.03):sat((t-59)/3.7))
       tipo=abs(s-eje)<curb?8:2
     }
     if(tipo===8){
       const su=s+.107*sin(.94*t)+.057*sin(.38*t)
       const sv=t+.025*sin(.97*s+.21*t)+.014*sin(2.3*s-.83*t)
       const U=floor(w*(128+su/4.6))%w,V=floor(w*(128+sv/4.6))%w
       const piedra=d[V*w+U],borde=sat((abs(s)-2.02)*1.22)
       const humedad=sat(.35+.28*sin(3.24*s+1.51*t)+.23*sin(2.16*t-1.82*s)+
          .14*sin(9.37*s+5.65*t)+.07*sin(15.33*t-7.2*s)+.29*borde-.00169*piedra)
       const brillo=sat((humedad-.52)*4)
       const f=(.25+.75*cielo)*piedra*(1-.2*humedad-.19*brillo)
       out[a]=(.71-.13*borde)*f+20*brillo
       out[a+1]=(.72-.215*borde)*f+23*brillo
       out[a+2]=(.81-.406*borde)*f+29*brillo
       continue
     }
     let c,f=1
     if(tipo===2){
       const [cx,sz]=rumboBaldosa[surfaceMap[k]>>>24]
       c=muestra(baldosa,dx*cx+dz*sz,dz*cx-dx*sz)
       f=.97
     }else if(tipo===3||tipo===12){
       c=muestra(pasto,x,z);f=.92
     }else if(tipo===9||tipo===10||tipo===13){
       c=muestra(tierra,x,z);f=tipo===9?.63:.91
     }else if(tipo===5)c=0x757070
     else if(tipo===6)c=0xb2bfca
     else if(tipo===7)c=0x4f98cf
     else if(tipo===4)c=0x8a6041
     else{
       c=muestra(calle,x,z)
       const mancha=sin(.92*x+.38*z)+.65*sin(1.35*z-.81*x)+.7*cos(.27*z+.41*x)
       const grano=muestra(calle,x*.341-z*.233,x*.233+z*.341)&255
       f=1+.042*mancha+.0059*(grano-62)
     }
     out[a]=(c&255)*f*cielo*(.963+sol*.123)
     out[a+1]=(c>>8&255)*f*cielo*.978
     out[a+2]=(c>>16&255)*f*(cielo*.88+.17-sol*.09)
   }
 }
 g.putImageData(im,0,0)
 guardar('suelo.webp',canvas.toBuffer('image/webp',95))
}
