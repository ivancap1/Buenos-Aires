'use strict'
// node obras.cjs /ruta/al/dist/de/la/web
// Extrae la máquina, la señalización y los materiales de la web. Los cortes
// comparten la malla de primer plano y un único atlas, en sus coordenadas locales.
const fs=require('node:fs'), path=require('node:path')
const {createCanvas,ImageData}=require('@napi-rs/canvas')
const leer=s=>fs.readFileSync(path.join(process.argv[2],s+'.js'),'utf8')
const dir=path.join(__dirname,'../GodotBollini/datos/obras')
fs.mkdirSync(dir,{recursive:true})
const base=leer('render').split('function camera(')[0]
const extraccion=leer('obra-vial')
  .replace('const t=cerca?18:lejos?6:9','const t=cerca?28:lejos?6:9')
  .replace('if(cerca)eje(u,h,v+Math.sign(v)*w,.099,.043,ocre,6)',`
    if(cerca)neumatico(u,h,v,r,w)
  `)
  .replace('tint(pigmento,b[0]>a[0]?1:.66)','mat===m.baliza?m.baliza:tint(pigmento,b[0]>a[0]?1:.66)')
  .replace('const alturaMaquina=altura(x,z)',`
    // Mangueras de retorno, pasamanos y soportes hidráulicos.
    for (const s of [-1,1]) {
      const a=[[-1.64,1.35],[-2.35,2.91],[-2.76,3.26],[-3.06,3.49],[-3.19,3.19],[-3.3,2.65]]
      for(let i=1;i<a.length;i++)brazo(a[i-1],a[i],s*.214,.014,.014,.013,negro)
      for (const [u,h] of [[-3.04,3.25],[-2.53,2.72],[-1.82,.93],[-3.676,.54]])
        eje(u,h,s*.235,.048,.014,aluminio,8)
      brazo([-.072,.997],[-.078,1.75],s*.883,.019,.019,.018,hierro)
      brazo([-.078,1.75],[-.08,2.183],s*.886,.019,.019,.018,oro)
      brazo([-.078,2.18],[.098,2.18],s*.886,.019,.019,.018,oro)
      brazo([.098,2.18],[.106,1.937],s*.886,.019,.019,.018,oro)
      brazo([.106,1.937],[.106,.969],s*.886,.019,.019,.018,hierro)
      caja(-.081,1.041,s*.83,.133,.076,.211,hierro)
      caja(.109,.988,s*.83,.102,.076,.211,hierro)
      caja(-1.153,2.901,s*.714,.191,.13,.08,negro)
      fin(-1.253,s*.714,2.922,.031,.075,-1,aluminio)
    }
    caja(-1.027,3.093,-.435,.212,.024,.209,negro)
    // Escobilla sobre el parabrisas inclinado y los dos tiradores de puerta.
    const parabrisas=(h,v)=>[.401-.2*(h-1.64)/1.288,h,v]
    for(const [u,v,h,k,l] of [[-.13,.34,2.832,2.124,.012],[-.07,.491,2.031,2.158,.016]]){
      const r=l/hypot(v-u,k-h),dv=r*(k-h),dh=r*(u-v)
      face(parabrisas(h-dh,u-dv),parabrisas(h+dh,u+dv),parabrisas(k+dh,v+dv),parabrisas(k-dh,v-dv),negro)
    }
    for(const lado of [-1,1]){
      caja(-.634,1.956,lado*.724,.211,.032,.025,carbon)
      caja(-.709,1.947,lado*.706,.021,.051,.042,negro)
      caja(-.559,1.947,lado*.706,.021,.051,.042,negro)
    }
    const alturaMaquina=altura(x,z)`)
const fuente=base+leer('cuadras')+extraccion+`
function neumatico(u,h,v,r,w) {
  // La cubierta tiene relieve incluso vista en escorzo y el centro sobresale
  // del flanco de goma. Radio nominal ajustado a la superficie de contacto.
  const s=Math.sign(v),exterior=v+s*w,tau=PI*2
  const goma=rgb(35,33,34),negro=rgb(26,25,26),metal=rgb(217,137,24),borde=rgb(80,63,42)
  const P=(a,b,radio)=>[u+cos(a)*r*radio,h+sin(a)*r*radio,v+b*w]
  function aro(a,b,r1,r2,c,n=24) {
    for(let i=0;i<n;i++){
      const l=tau*i/n,d=tau*(i+1)/n
      face(P(l,a,r1),P(d,a,r1),P(d,b,r2),P(l,b,r2),tint(c,.86+.11*sin(l)))
    }
  }
  aro(1*s,1.04*s,.56,.58,borde)
  aro(1.04*s,1.045*s,.58,.527,metal)
  aro(1.045*s,1.01*s,.527,.505,borde)
  aro(1.003*s,1.127*s,.275,.243,metal)
  aro(1.127*s,1.127*s,.243,.16,metal)
  aro(1.127*s,1.13*s,.16,.135,borde)
  aro(1.13*s,1.16*s,.135,0,metal,12)
  for(let i=0;i<8;i++){
    const alpha=tau*i/8
    const U=u+cos(alpha)*r*.248,H=h+sin(alpha)*r*.248
    for(let j=0;j<6;j++){
      const v1=exterior+s*w*.133,v2=v1+s*.012
      const mut=(k,z)=>[U+r*.027*cos(k*PI/3),H+r*.027*sin(k*PI/3),z]
      face(mut(j,v1),mut(j+1,v1),mut(j+1,v2),mut(j,v2),borde)
      face(mut(j,v2),mut(j+1,v2),[U,H,v2],[U,H,v2],rgb(146,135,118))
    }
  }
  // Tacos de caucho con el patrón de la banda de rodamiento.
  for(let i=0;i<24;i++)for(const lado of [-1,1]){
    const a=tau*i/24,largo=.109
    const bloque=d=>[P(a,lado*.017,d),P(a+largo,lado*.017,d),
        P(a+largo+.116,lado*.983,d),P(a+.116,lado*.983,d)]
    const e=bloque(.993),f=bloque(1.019)
    face(...f,goma)
    for(const k of [0,1,2,3]){
      const j=(k+1)%4
      face(e[k],e[j],f[j],f[k],k===1?rgb(55,54,53):negro)
    }
  }
}
const altura=()=>0
return {faces,obraVial,cortesDeCalle}
`
const {faces,obraVial,cortesDeCalle}=new Function('OffscreenCanvas',fuente)(function(w,h){return createCanvas(w,h)})
const cruces=cortesDeCalle.filter(p=>Math.hypot(p.x-2463.5,p.z-1862.7)<=1500)
if(cruces.some(p=>p.ancho!==cruces[0].ancho))throw Error('Revisar ancho de la valla en el nuevo corte')
obraVial({...cruces[0],x:0,z:0,dx:1,dz:0},0)
const m=obraVial.materiales
const ancho=2048,alto=1024
const atlas=createCanvas(ancho,alto), g=atlas.getContext('2d')
const teselas=new Map()
const piezas={
  barrera:[8,8,4],desvio:[8,280,4],precaucion:[8,744,4],cinta:[8,936,4,4],
  goma:[792,8,0],vidrio:[1192,8,2],dibujo:[1716,8,0],pintura:[792,472,1],
  rejilla:[1716,152,0],marca:[792,616,0],ripio:[1192,472,0],
  cono:[1716,296,4],baliza:[1872,296,3],sombra:[1464,472,5],
}
for(const [nombre,[x,y,tipo,veces=1]] of Object.entries(piezas)){
  const mat=m[nombre],{d,w,h}=mat.levels[0]
  const lienzo=createCanvas(w,h)
  lienzo.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(d.buffer),w,h),0,0)
  // Seis píxeles de sangrado evitan bordes de otro material al activar mipmaps.
  for(let i=0;i<veces;i++){
    const j=x+i*w
    g.drawImage(lienzo,j,y)
    for(const lado of [0,1]) {
      const a=lado?w-1:0,b=lado?h-1:0
      g.drawImage(lienzo,0,b,w,1,j,lado?y+h:y-6,w,6)
      if((!lado&&i===0)||(lado&&i===veces-1))
        g.drawImage(lienzo,a,0,1,h,lado?j+w:j-6,y,6,h)
    }
  }
  teselas.set(mat,[x,y,w,h,tipo])
}
g.fillStyle='#fff'
g.fillRect(1420,750,160,160)
const pos=[],uv=[],extra=[],color=[]
const norma=(a,b,c)=>{
  const x=b[0]-a[0],y=b[1]-a[1],z=b[2]-a[2],u=c[0]-a[0],v=c[1]-a[1],w=c[2]-a[2]
  const n=[y*w-z*v,z*u-x*w,x*v-y*u],l=Math.hypot(...n)
  return n.map(k=>k/(l||1))
}
for(const cara of faces){
  const {verts,mat}=cara
  const [x,y,w,h,tipo]=mat.plain===undefined?teselas.get(mat):[1500,830,1,1,6]
  const base=mat.plain??0xffffff
  const n=norma(verts[0],verts[1],verts[2])
  if(!n.some(Boolean))continue
  const directo=Math.abs(n[0]*.566+n[1]*.758+n[2]*.315)
  const k=tipo===4||tipo===3?1:.815+.178*directo
  for(const [u,s,v,i,j] of verts){
    pos.push(u,s,v)
    uv.push((x+.5+(w-1)*i)/ancho,(y+.5+(h-1)*j)/alto)
    extra.push(tipo,directo)
    const sombra=tipo===5?1:k*(.78+.22*Math.min(1,s*3.6))
    color.push(sombra*(base&255)/255,sombra*(base>>8&255)/255,sombra*(base>>16&255)/255,1)
  }
}
const bytes=a=>Buffer.from(Float32Array.from(a).buffer)
fs.writeFileSync(path.join(dir,'equipo.bin'),Buffer.concat([pos,uv,extra,color].map(bytes)))
fs.writeFileSync(path.join(dir,'vial.webp'),atlas.toBuffer('image/webp',94))
const ubicaciones=cruces.map(({id,x,z,nombre,dx,dz})=>[id,nombre,+((x-2451).toFixed(4)),+((z-1867).toFixed(4)),dx,dz])
fs.writeFileSync(path.join(dir,'cortes.json'),JSON.stringify(ubicaciones))
console.log('Obras',cruces.length,'caras del modelo compartido',pos.length/12,'materiales',teselas.size)
