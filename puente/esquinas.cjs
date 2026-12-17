// Cuatro esquinas de Recoleta. Coordenadas en metros, frentes sobre X=0 y Z=0.
// node puente/esquinas.cjs /ruta/al/dist
'use strict'
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const fs=require('node:fs'),path=require('node:path')
const dist=process.argv[2],out=path.join(__dirname,'../GodotBollini/datos/esquinas')
fs.mkdirSync(out,{recursive:true})
const {abs,sin,cos,PI,hypot,min,max,floor}=Math
const canvas=createCanvas(2048,2048),g=canvas.getContext('2d')
const blanco=[29,1300,6,6],reja=[1268,920,368,213],flores=[1650,920,384,322]
const leyendas=[[621,1593,589,72],[621,1688,589,72],[621,1782,589,72]],esquinero=[1302,1277,312,445]
const reloj=[1650,1268,384,384],friso=[12,378,1224,32],vidrios=[]
const salones=[[1268,8,376,440],[1654,8,376,440],[1268,460,376,440],[1654,460,376,440]]
const piedra=Array.from({length:9},(_,i)=>[5+i%3*418,5+[0,390,773][floor(i/3)],416,[389,382,478][floor(i/3)]])
let seed=459211
function azar(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
function tex(t,fn){g.save();g.translate(t[0],t[1]);g.beginPath();g.rect(0,0,t[2],t[3]);g.clip();fn(t[2],t[3]);g.restore()}
function linea(x,y,u,v,c,w=3){g.lineWidth=w;g.strokeStyle=c;g.beginPath();g.moveTo(x,y);g.lineTo(u,v);g.stroke()}
function circulo(x,y,r,c){g.beginPath();g.arc(x,y,r,0,PI*2);g.fillStyle=c;g.fill()}
async function materiales(){
 const cargar=f=>loadImage(path.join(dist,'assets',f))
 g.drawImage(await cargar('piedra-paris.png'),4,4)
 g.fillStyle='white';g.fillRect(8,1268,62,62)
 const local=await cargar('locales.webp')
 salones.forEach((t,i)=>g.drawImage(local,543*i,0,541,722,...t))
 const entrada=await cargar('portal-1.webp')
 g.drawImage(entrada,43,21,397,526,...esquinero)
 for(const [i,t] of leyendas.entries()){
  tex(t,(w,h)=>{
   g.fillStyle=['#213a37','#282628','#662a24'][i];g.fillRect(0,0,w,h)
   linea(0,4,w,4,'#af965f',2);linea(0,h-5,w,h-5,'#af965f',2)
   g.fillStyle='#ecdab5';g.font=(i===0?'bold 44px serif':'bold 37px serif')
   g.textAlign='center';g.textBaseline='middle'
   g.fillText(['LA   EQUITATIVA','BAR  DE  LA  ESQUINA','CASA  DE  MODAS'][i],w*.5,h*.5)
  })
 }
 const pisos=await cargar('pisos.webp')
 for(let i=0;i<6;i++){
  const t=[86+205*i,1271,192,241]
  vidrios.push(t)
  const x=[107,337,646][i%3]+(i>2?890:0)
  g.drawImage(pisos,x,54+(floor(i/3))*215,143,98,...t)
 }
 tex(reja,(w,h)=>{
  const c='#272225'
  for(const a of [6,18,99,197,208])linea(0,a,w,a,c,6)
  for(let i=0;i<6;i++){
   const x=61*i+30
   linea(x-30,0,x-30,h,c,5)
   for(const y of [57,150]){
    g.lineWidth=5;g.strokeStyle=c;g.beginPath()
    g.moveTo(x-29,y);g.bezierCurveTo(x-19,y-45,x+21,y-45,x+29,y)
    g.bezierCurveTo(x+21,y+45,x-19,y+45,x-29,y);g.stroke()
    circulo(x,y,5,'#9e8253')
   }
   linea(x,0,x,206,c,3)
  }
 })
 tex(flores,(w,h)=>{
  for(let i=0;i<95;i++){
   let x=16+azar()*(w-32),y=70+azar()*45
   const l=(i%4===0?162:30)*azar()
   for(let j=0;j<l;j+=9){
    const a=x+azar()*11-5,b=y+10
    linea(x,y,a,b,'#354220',2)
    x=a;y=b
    g.fillStyle=['#445421','#384d2e','#71813e','#536433'][i%4]
    g.beginPath();g.ellipse(x+(j%2?5:-4),y,6,10,j%2?-.57:.57,0,PI*2);g.fill()
   }
  }
  for(let i=0;i<780;i++){
   const x=18+azar()*(w-36),y=35+sin(x/37)*16+azar()*109
   g.fillStyle=['#263b29','#536b2b','#789644','#355327','#64803a','#9cac53'][floor(azar()*6)]
   g.beginPath();g.ellipse(x,y,7+azar()*4,14+azar()*9,azar()*PI,0,PI*2);g.fill()
  }
  for(let i=0;i<59;i++){
   const x=18+azar()*(w-36),y=27+sin(x/37)*16+azar()*82
   for(let j=0;j<7;j++)circulo(x+azar()*20-10,y+azar()*16-8,3+azar()*4,['#8f2440','#ff756e','#c14c52'][j%3])
  }
 })
 tex(reloj,(w,h)=>{
  g.translate(w/2,h/2)
  for(const [r,c] of [[191,'#2d2b2a'],[183,'#b8995b'],[177,'#544733'],[169,'#f3e3be'],[115,'#504130'],[112,'#e4cfab']])circulo(0,0,r,c)
  g.font='bold 34px serif';g.fillStyle='#312729';g.textAlign='center';g.textBaseline='middle'
  for(const n of ['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']){
    g.fillText(n,0,-133)
    for(let a=0;a<5;a++){linea(0,-167,0,a?-157:-149,'#453626',a?2:4);g.rotate(PI/30)}
  }
  linea(0,0,107,-51,'#2e2421',9);linea(0,0,-67,-44,'#2e2421',13);circulo(0,0,14,'#7b5329')
 })
 // Revoque, chorreaduras y humedad. El material combina escalas en el sombreado.
 const ruido=g.createImageData(512,512)
 const grillas=[]
 for(let j=0;j<8;j++)grillas.push(Array.from({length:(4<<j)**2},azar))
 function muestra(x,y,i){
   const m=4<<i,t=grillas[i]
   x=x*m/512;y=y*m/512
   const a=floor(x),b=floor(y),c=(a+1)%m,d=(b+1)%m
   x-=a;y-=b
   return (t[b*m+a]*(1-x)+t[b*m+c]*x)*(1-y)+(t[d*m+a]*(1-x)+t[d*m+c]*x)*y
 }
 for(let y=0,k=0;y<512;y++)for(let x=0;x<512;x++){
   let f=0
   for(let j=0;j<8;j++)f+=muestra(x,y,j)*(.71**j)
   ruido.data[k++]=f*78;ruido.data[k++]=(muestra(x,y,3)+muestra(x,y,5)+muestra(x,y,6))*85
   ruido.data[k++]=azar()*255;ruido.data[k++]=255
 }
 g.putImageData(ruido,64,1530)
}
const marfil=[.86,.814,.726],tiza=[.904,.88,.81],hueso=[.78,.735,.665],gris=[.685,.655,.591],oro=[.61,.45,.23],cobre=[.286,.38,.34],fierro=[.109,.107,.12],sombra=[.28,.245,.216],plomo=[.343,.343,.36],vidrio=[.18,.225,.26],vela=[1,1,1],basalto=[.357,.351,.345]
let pos,uv,uv2,tinte
const color=(c,f)=>c.map(x=>min(x*f,1))
const mat=(t,c=vela,m=0,id=0)=>({t,c,m,id})
const piedraF=(idx,m=0)=>mat(piedra[idx],vela,m)
const bandas=mat(friso)
function cara(a,b,c,d,m,k=1,sombraPie=1){
   const [x,y,w,h]=m.t||blanco,col=m.c||m
   let i=0
   for(const p of [a,b,c,d]){
    pos.push(...p)
    // La dirección del frente recorre la fachada de derecha a izquierda para el peatón.
    uv.push((x+.6+(i===1||i===2?0:w-1.2))/2048,(y+.6+(i>1?h-1.2:0))/2048)
    uv2.push(m.m||0,m.id||0)
    const f=k*(i>1?sombraPie:1)
    tinte.push(col[0]*f,col[1]*f,col[2]*f,1)
    i++
   }
}
// El contorno recorre el frente desde el eje +Z hasta +X y cierra por los fondos.
const L=[0,2.4],R=[2.4,0],perfil=[[0,12],L,R,[12,0],[12,12]]
function frente(a,b){
 const dx=b[0]-a[0],dz=b[1]-a[1],l=hypot(dx,dz)
 const X=dx/l,Z=dz/l
 const p=(s,h,d)=>[a[0]+X*s+Z*d,h,a[1]+Z*s-X*d]
 const sol=.91+.09*(X+.31*Z)
 function panel(s,t,h,y,d,m,k=1,f=1){cara(p(s,y,d),p(t,y,d),p(t,h,d),p(s,h,d),m,k*sol,f)}
 function caja(s,t,h,y,d,e,m,k=1){
  const a=p(s,y,d),b=p(t,y,d),c=p(t,h,d),j=p(s,h,d)
  const A=p(s,y,e),B=p(t,y,e),C=p(t,h,e),J=p(s,h,e)
  cara(A,B,C,J,m,k*sol);cara(a,A,J,j,m,.68*k);cara(B,b,c,C,m,.84*k)
  cara(a,b,B,A,m,1.06*k);cara(j,c,C,J,m,.58*k)
 }
 return {p,panel,caja,l,sol}
}
function losa(piso,y,material){
 const centro=[6,y,6]
 for(let i=0;i<piso.length;i++){
  const a=piso[i],b=piso[(i+1)%piso.length]
  cara([a[0],y,a[1]],[b[0],y,b[1]],centro,centro,material)
 }
}
function borde(piso,y,t,d,e,m,f=1){
 const punto=(a,y,d)=>{
   if(a==L)return [-d,y,2.4-d*.41421]
   if(a==R)return [2.4-d*.41421,y,-d]
   return [a[0]===0?-d:a[0],y,a[1]===0?-d:a[1]]
 }
 for(let i=0;i<3;i++){
  const a=piso[i],b=piso[i+1]
  cara(punto(a,t,e),punto(b,t,e),punto(b,y,d),punto(a,y,d),m,[.86,.96,1.][i]*f)
 }
}
function cornisa(y,d,h,m,classic=false){
 borde(perfil,y,y+h*.34,0,d,gris,.76)
 borde(perfil,y+h*.34,y+h,d,d,m)
 if(classic)borde(perfil,y+h*.42,y+h*.73,d+.01,d+.01,bandas)
 borde(perfil,y+h,y+h,d,0,tiza)
}
function anillo(x,z,perfiles,n,desfase=0){
 for(let i=0;i<n;i++){
  let alpha=i*2*PI/n+desfase,beta=alpha+PI*2/n
  const p=(a,[r,h])=>[x+r*cos(a),h,z+r*sin(a)]
  for(let j=1;j<perfiles.length;j++){
    let a=perfiles[j-1],b=perfiles[j]
    cara(p(alpha,b),p(beta,b),p(beta,a),p(alpha,a),b[2],.90-.105*sin(alpha)-.09*cos(alpha))
  }
 }
}
function baranda(f,a,b,y,vuelo,clasica=true){
 const {p,caja,panel}=f,m=clasica?fierro:gris
 caja(a-.04,b+.04,y-.14,y+.032,0,vuelo+.075,hueso)
 caja(a-.05,b+.05,y+.024,y+.048,.01,vuelo+.095,tiza)
 const h=y+.834
 caja(a-.01,b+.01,h,h+.05,vuelo-.018,vuelo+.042,m)
 if(clasica){
  const w=(b-a)*.5
  for(const s of [a,a+w])panel(s,s+w,y+.028,h,vuelo,mat(reja,vela,2))
 }else{
  for(let i=1;i<11;i++){
    let s=a+i*(b-a)/11
    panel(s-.015,s+.015,y+.04,h,vuelo,m)
  }
  for(const z of [.12,.66])panel(a,b,y+z,y+z+.033,vuelo,m)
 }
 for(const u of [a,b]){
  caja(u-.026,u+.026,y+.025,h+.025,vuelo-.025,vuelo+.025,m)
  cara(p(u,h,.02),p(u,h,vuelo),p(u,y+.02,vuelo),p(u,y+.02,.02),mat(reja,vela,2))
  if(clasica)caja(u-.07,u+.07,y-.36,y-.135,.01,vuelo*.58,gris)
 }
}
function maceta(f,m,y,d,l=.82){
 const {caja,panel}=f
 caja(m-l/2,m+l/2,y,y+.21,d-.28,d,[.52,.24,.15])
 panel(m-l*.66,m+l*.66,y-.43,y+.47,d+.12,mat(flores,vela,2))
}
function ojiva(f,c,y,r,d,m,agujero=false){
 const {p,caja}=f
 const pt=(a,r)=>p(c+r*cos(a),y+r*sin(a),d)
 const n=agujero?24:16
 for(let i=0;i<n;i++){
  let a=i*PI*2/n,b=(i+1)*PI*2/n
  if(agujero)cara(pt(a,r),pt(b,r),pt(b,r*.81),pt(a,r*.81),m,.87-.13*sin(a))
  let t=agujero?.81:1.
  cara(pt(a,r*t),pt(b,r*t),p(c,y,d),p(c,y,d),agujero?vidrio:m)
 }
}
function pie(f,tipo,i){
 const {p,panel,caja,l}=f
 const corte=i==1,clasico=tipo===3,comercio=tipo===0||(!corte&&!clasico)
 panel(0,l,-.18,4.16,0,gris)
 const n=corte?1:clasico?3:2
 for(let j=0;j<n;j++){
   const a=l*j/n,b=l*(j+1)/n,c=(a+b)/2
   if(corte && (tipo===1||tipo===2)){
     panel(.02,l-.02,.03,4.13,.013,tipo===2?marfil:gris)
     panel(.35,l-.35,.071,3.67,.047,mat(esquinero,vela,4,6))
     for(const u of [.38,l-.38])caja(u-.147,u+.147,0,3.79,.03,.21,gris)
     caja(.17,l-.17,3.65,3.83,.029,.53,hueso)
     caja(.25,l-.25,.005,.094,.04,.34,basalto)
     continue
   }
   if(comercio){
     const h=tipo===0?3.96:3.63
     const salon=tipo===0?(corte?1:(i===2&&j===1?0:3)):(j%2===0?((i===2&&tipo===2||i===0&&tipo===1)?3:0):1)
     const tela=salon===0?mat(leyendas[1],vela,1):mat(leyendas[2],vela,1)
     const local=salones[salon].slice()
     if(salon===3&&i===0){
      local[2]/=2
      local[0]+=local[2]*j
     }
     panel(a+.115,b-.115,.035,h,.026,mat(local,vela,1,j+i*2),1,.85)
     if(salon===0){
       const m=[.116,.231,.218]
       cara(p(a+.11,3.49,.09),p(b-.11,3.49,.09),p(b-.11,2.96,.82),p(a+.11,2.96,.82),m)
       caja(a+.11,b-.11,2.75,2.96,.768,.82,m)
       panel(a+.13,b-.13,3.49,3.91,.115,tela)
     }
     for(const x of [a+.13,c,b-.13])caja(x-.04,x+.04,.085,h,.028,.10,fierro)
     caja(a+.09,b-.09,h-.62,h-.564,.03,.115,fierro)
     caja(a+.1,b-.1,.007,.10,.02,.24,basalto)
   }else{
     panel(a,b,.032,4.16,.023,piedraF(corte?7:3+j%3,3))
     for(const x of [a+.19,b-.19]){
       caja(x-.145,x+.145,.053,3.71,.028,.129,mat([5,780,64,415]))
       caja(x-.174,x+.174,.01,.433,.027,.181,gris)
       caja(x-.18,x+.18,3.34,3.51,.05,.212,hueso)
     }
     if(corte){
       caja(a+.24,b-.24,.004,.086,.02,.55,basalto)
       caja(a+.37,b-.37,.086,.17,.02,.32,gris)
       caja(c-.027,c+.027,.16,2.6,.04,.081,sombra)
     }else{
       caja(a+.21,b-.21,.028,.35,.02,.164,basalto)
       caja(a+.22,b-.22,.35,.41,.02,.21,hueso)
     }
   }
 }
 const extremos=corte?[.089,l-.089]:[.08,l-.08]
 for(let x of extremos)caja(x-.085,x+.085,0,4.04,.03,.2,mat([5,780,66,415]))
 if(tipo===0){
   caja(.07,l-.07,3.30,4.035,.05,.153,[.19,.205,.2])
   if(corte)panel(.067,l-.067,3.30,3.72,.173,mat(leyendas[0],vela,1))
   if(i===0)panel(1.61,l-1.61,3.33,3.703,.172,mat(leyendas[2],vela,1))
 }
}
function carpinteria(f,x,y,w,h,d,j,aluminio=false){
 const {panel,caja}=f,a=x-w/2,b=x+w/2
 const ceniza=aluminio?[.52,.52,.48]:sombra
 
 panel(a,b,y,y+h,d+.016,mat(vidrios[j%6],vela,4,12+j),1,.89)
 for(const u of [a,x,b])caja(u-.026,u+.026,y,y+h,d+.009,d+.067,ceniza)
 caja(a,b,y+h-.35,y+h-.311,d+.008,d+.062,ceniza)
 caja(a-.065,b+.065,y-.112,y,d,d+.145,hueso)
 caja(a-.04,b+.04,y+h,y+h+.094,d,d+.095,gris)
}
function equitativa(f,idx,y,j){
 const {p,panel,caja,l}=f
 const n=4
 for(let i=0;i<n;i++){
  const a=i*l/n,b=(i+1)*l/n,m=(a+b)/2
  panel(a,b,y,y+3.18,.009,[.785,.759,.70],.999,.89)
  carpinteria(f,m,y+.57,1.14,2.16,.033,idx+j+i)
  if(j<6){
    caja(a+.023,a+.45,y,y+3.18,.024,.198,hueso)
    caja(a+.07,a+.40,y,y+3.18,.198,.243,marfil)
  }else{
    caja(m-.75,m+.75,y+2.772,y+2.88,.035,.252,tiza)
    for(const s of [m-.562,m+.562])
     caja(s-.085,s+.085,y+2.62,y+2.77,.036,.19,hueso)
  }
  if(j===1||j===5)baranda(f,m-.81,m+.81,y+.4,.302,true)
 }
}
function curva(x,z,r,n){
 return Array.from({length:n+1},(_,i)=>[x-r*cos(i*PI/2/n),z-r*sin(i*PI/2/n)])
}
function balaustrada(x,z,r,s,y,h,m,tapa=false){
 const n=20
 const a=curva(x,z,r,n),b=curva(x,z,s,n)
 const p=(perfil,k,h)=>[perfil[k][0],h,perfil[k][1]]
 for(let i=0;i<n;i++){
   const A=p(a,i,y),B=p(a,i+1,y),C=p(a,i+1,y+h),D=p(a,i,y+h)
   const E=p(b,i,y),F=p(b,i+1,y),G=p(b,i+1,y+h),H=p(b,i,y+h)
   cara(H,G,F,E,m,.85+i*.009,.88)
   if(tapa){
    cara(A,B,C,D,m,.76)
    cara(D,C,G,H,m,1.04)
    cara(E,F,B,A,m,.65)
    if(i===0)cara(D,H,E,A,m,.8)
    if(i===n-1)cara(B,F,G,C,m,.8)
   }
 }
}
function cupula(x,z,r,y,h,tipo){
 const patina=tipo===3?cobre:gris
 const perfil=[[r,y],[r+.06,y+.17,marfil],[r+.06,y+.32,gris],[r*.97,y+.36,hueso]]
 for(let j=0;j<10;j++){
   const ang=(j+1)*PI*.046
   perfil.push([r*.955*cos(ang),y+.36+h*sin(ang),color(patina,1-.012*j)])
 }
 perfil.push([r*.14,y+h+.44,patina],[0,y+h+.44,patina])
 anillo(x,z,perfil,28)
 for(let i=0;i<14;i++){
  const a=i*PI/7,ba=a+.029
  const p=(ang,j)=>[x+(perfil[j][0]+.031)*cos(ang),perfil[j][1],z+(perfil[j][0]+.031)*sin(ang)]
  for(let j=3;j<13;j++)cara(p(a,j),p(ba,j),p(ba,j+1),p(a,j+1),tipo===3?[.18,.24,.20]:hueso)
 }
 let t=y+h+.44
 anillo(x,z,[[.28,t],[.28,t+.23,patina],[.34,t+.28,gris],[.21,t+.52,patina],[.045,t+.65,patina],[.025,t+(tipo===3?2.85:1.25),oro],[0,t+1.3,oro]],10)
}
function torreE(y){
 const x=2.58,z=x
 anillo(x,z,[[2.66,4.1],[2.66,y,marfil],[2.70,y+.43,tiza],[2.47,y+.55,gris],[2.43,y+1.78,marfil],[2.14,y+1.95,hueso],[2.14,y+3.54,marfil],[2.23,y+3.78,gris],[2.27,y+3.92,tiza],[1.94,y+4.11,hueso],[1.94,y+5.34,marfil],[1.9,y+5.54,hueso],[1.67,y+5.62,tiza]],36)
 const c=curva(x,z,2.72,3)
 for(let i=0;i<3;i++){
   const f=frente(c[i],c[i+1])
   for(let j=0;j<8;j++){
     const t=4.16+j*3.18
     carpinteria(f,f.l/2,t+.59,.775,2.14,.071,9+j+i)
   }
   for(const j of [0,f.l]){
    const p=f.p(j,0,.04)
    anillo(p[0],p[2],[[.141,4.22],[.106,y-.29,hueso],[.172,y-.192,tiza],[.162,y-.02,gris]],6)
   }
 }
 for(const j of [2,6,8]){
   const t=4.16+j*3.18-.12
   anillo(x,z,[[2.61,t-.17],[2.86,t,gris],[2.86,t+.135,tiza],[2.64,t+.15,marfil]],36)
 }
 for(let j=0;j<16;j++){
  const p=a=>[x+2.18*cos(a),z+2.18*sin(a)]
  const f=frente(p(j*PI/8),p((j+1)*PI/8))
  f.panel(.25,f.l-.25,y+2.15,y+3.32,.035,plomo)
  f.panel(.35,f.l-.35,y+2.16,y+3.25,.049,vidrio)
 }
 cupula(x,z,1.69,y+5.61,2.12,0)
}
function racional(f,idx,y,j){
 const {p,panel,caja,l}=f
 if(idx===1){
  caja(l*.51-.81,l*.51+.81,y,y+3.02,.003,.141,[.594,.651,.684])
  ojiva(f,l*.51,y+1.67,.464,.155,tiza,true)
  panel(l*.51-.355,l*.51+.355,y+1.65,y+1.687,.175,gris)
  return
 }
 for(let i=0;i<3;i++){
   const x=l*(i+.5)/3,a=x-1.49,b=x+1.49
   const conVista=i!==(idx===0?0:2)
   if(conVista){
    panel(a,b,y+.06,y+2.85,.017,gris)
    carpinteria(f,x,y+.133,2.29,2.355,.037,15+i+j,true)
    if((j*2+idx+i)%5===0){
      const t=y+2.515
      panel(x-1.12,x+1.12,t-1.28,t,.125,[.44,.441,.431])
      for(let k=0;k<12;k++)panel(x-1.12,x+1.12,t-.102*k,t-.102*k+.021,.137,hueso)
    }
    baranda(f,a,b,y,.845,false)
    if((j+i+idx)%4===0)maceta(f,x+(i?.63:-.57),y+.37,.81,.84)
   }else{
    carpinteria(f,x,y+.87,1.89,1.54,.018,8+j,true)
    const ku=x+(idx===0?-.73:.73)
    if(j%3!==1){
     caja(ku-.41,ku+.41,y+.222,y+.714,.02,.375,hueso)
     ojiva(f,ku+.08,y+.476,.185,.389,basalto,true)
     for(let z=-1;z<=1;z++)panel(ku-.22,ku+.36,y+.47+z*.07,y+.484+z*.07,.394,hueso)
    }
   }
 }
}
function moderno(f,idx,y,j){
 const {p,panel,caja,l}=f
 if(idx===1)return
 let inicio=idx===0?0:2.09
 let largo=l-2.09
 for(let i=0;i<2;i++){
   const x=inicio+largo*(i+.5)/2
   const w=(i===0)!==(idx===0)?1.71:2.61
   carpinteria(f,x,y+.83,w,1.59,.024,16+j+i+idx,true)
   if((i*3+j+idx)%4===1){
      for(let k=0;k<14;k++)panel(x-w/2,x+w/2,y+2.44-.078*k,y+2.50-.078*k,.136,gris)
   }
 }
}
function mirador(y,j){
 const c=4.4
 const arco=curva(c,c,4.4,7)
 for(let i=0;i<7;i++){
   const f=frente(arco[i],arco[i+1])
   f.panel(0,f.l,y,y+3.18,0,hueso)
   if(i==2||i==3||i==4){
    f.panel(0,f.l,y+.06,y+2.89,.09,mat(vidrios[(i+j)%6],vela,4,j+i))
    f.caja(0,.055,y+.04,y+2.93,.101,.153,gris)
   }
 }
 // La losa redondeada, el antepecho y los pasamanos son tres cuerpos separados.
 balaustrada(c,c,3.92,5.25,y-.163,.23,tiza,true)
 balaustrada(c,c,5.15,5.255,y+.066,.70,[.865,.84,.78],true)
 balaustrada(c,c,5.126,5.30,y+.766,.058,marfil,true)
 balaustrada(c,c,5.186,5.22,y+1.05,.044,plomo,true)
 for(let i=0;i<=6;i++){
   const ang=i*PI/12
   anillo(c-5.21*cos(ang),c-5.21*sin(ang),[[.025,y+.812],[.025,y+1.067,plomo]],4)
 }
 if(j%2===1){
    const arc=curva(c,c,5.36,9)
    const f=frente(arc[3],arc[6]);maceta(f,f.l*.5,y+.726,.134,1.55)
 }
}
function frances(f,idx,y,j){
 const {p,panel,caja,l}=f
 const n=idx===1?1:3
 for(let i=0;i<n;i++){
   const a=l*i/n,b=l*(i+1)/n,x=(a+b)/2
   const t=j===0?3:0
   panel(a,b,y,y+3.54,.019,piedraF(t+(i+idx+j)%3,3))
   caja(a+.51,b-.51,y+.134,y+.243,.029,.185,hueso)
   if(j>0){
    for(const u of [x-.552,x+.552])caja(u-.034,u+.034,y+.215,y+2.71,.031,.11,sombra)
    caja(x-.019,x+.019,y+.198,y+2.71,.031,.108,sombra)
    if(j===1||i===1||idx===1)baranda(f,x-.918,x+.918,y+.199,idx===1?.77:.605,true)
    if((i+idx+j)%4===0)maceta(f,x,y+.59,.664,.77)
   }
   for(const u of [a+.22,b-.22]){
     caja(u-.104,u+.104,y,y+3.54,.024,.155,mat([8,50,47,305]))
     caja(u-.126,u+.126,y+3.2,y+3.39,.024,.201,gris)
     caja(u-.144,u+.144,y+3.39,y+3.485,.024,.248,marfil)
   }
 }
}
function cupulaReloj(y){
 const x=1.97,z=x
 anillo(x,z,[[2.31,y-.25],[2.31,y+.4,hueso],[1.93,y+.57,gris],[1.93,y+3.91,marfil],[2.03,y+3.99,gris],[2.076,y+4.16,marfil],[1.96,y+4.36,gris],[1.84,y+4.46,marfil]],16,PI/16)
 for(let i=0;i<8;i++){
   const p=a=>[x+2.032*cos(a),z+2.032*sin(a)]
   const a=i*PI/4
   const f=frente(p(a-PI/8),p(a+PI/8)),u=f.l*.5
   f.caja(.038,f.l-.038,y+.43,y+3.81,.06,.127,mat([7,33,50,268]))
   if(i%2){
    const t=y+2.57
    f.panel(u-.68,u+.68,t-.68,t+.68,.151,mat(reloj,vela,5))
    f.caja(u-.48,u+.48,y+.55,y+1.8,.135,.153,sombra)
    f.panel(u-.443,u+.443,y+.61,y+1.72,.16,mat(vidrios[i%6],vela,4,i))
   }else f.panel(u-.554,u+.554,y+.73,y+3.58,.14,piedraF(3+i%3,3))
   for(const s of [0,f.l]){
     f.caja(s-.08,s+.08,y+.53,y+3.85,.058,.217,gris)
     f.caja(s-.126,s+.126,y+3.68,y+3.89,.067,.265,marfil)
   }
 }
 cupula(x,z,1.85,y+4.40,2.39,3)
}
function construir(tipo){
 pos=[];uv=[];uv2=[];tinte=[]
 const n=[8,7,5,3][tipo],paso=[3.18,3.02,3.18,3.54][tipo]
 const alto=4.16+n*paso
 const frenteA=[marfil,[.784,.829,.858],[.872,.858,.803],hueso][tipo]
 for(let i=0;i<5;i++){
   const f=frente(perfil[i],perfil[(i+1)%5])
   if(i<3){
    pie(f,tipo,i)
    if(tipo!==2)f.panel(0,f.l,4.06,alto+.12,0,frenteA)
    else if(i===0)f.panel(0,f.l-2,4.06,alto+.12,0,frenteA)
    else if(i===2)f.panel(2,f.l,4.06,alto+.12,0,frenteA)
    for(let j=0;j<n;j++){
     const t=4.16+j*paso
     if(tipo===0&&i!==1)equitativa(f,i,t,j)
     if(tipo===1)racional(f,i,t,j)
     if(tipo===2)moderno(f,i,t,j)
     if(tipo===3)frances(f,i,t,j)
    }
   }else{
    f.panel(0,f.l,-.18,alto+.19,0,color(frenteA,.78),1,.86)
    for(let j=0;j<n;j++){
      const t=4.16+paso*j
      for(let k=0;k<3;k++){
       const s=(k+.5)*4
       f.panel(s-.65,s+.65,t+.83,t+2.31,.014,mat(vidrios[(j+k)%6],gris,4,k+j))
       f.panel(s-.032,s+.032,t+.83,t+2.31,.023,sombra)
      }
    }
   }
 }
 losa(perfil,alto+.147,gris)
 cornisa(3.933,.38,.266,hueso,tipo===3)
 if(tipo===0){
  for(let i of [2,6])cornisa(4.13+i*paso,.302,.149,hueso)
  cornisa(3.725,.67,.27,marfil)
  cornisa(alto-.27,.48,.451,tiza,true)
  torreE(alto)
 }else if(tipo===1){
  cornisa(alto-.22,.46,.472,marfil)
  anillo(9.6,8.1,[[1.84,alto+.135],[1.84,alto+3.2,gris],[1.91,alto+3.29,marfil],[1.91,alto+3.45,hueso],[0,alto+3.45,hueso]],14)
  anillo(7.8,7.3,[[.068,alto],[.04,alto+5.95,plomo]],6)
 }else if(tipo===2){
  for(let j=0;j<n;j++)mirador(4.16+j*paso,j)
  balaustrada(4.4,4.4,.002,5.25,alto-.11,.286,tiza,true)
  balaustrada(4.4,4.4,4.32,4.43,alto+.174,.75,hueso,true)
  cornisa(alto-.12,.293,.33,marfil)
  const plano=[[1.6,12],[1.6,4.8],[4.8,1.6],[12,1.6],[12,12]]
  for(let i=0;i<5;i++){
   const f=frente(plano[i],plano[(i+1)%5])
   f.panel(0,f.l,alto+.137,alto+2.81,0,hueso)
   f.panel(0,f.l,alto+2.66,alto+2.83,.015,tiza)
   if(i<3)f.panel(.32,f.l-.32,alto+.81,alto+2.03,.014,vidrio)
  }
  losa(plano,alto+2.81,gris)
 }else{
  cornisa(4.16+paso-.17,.364,.28,marfil,true)
  cornisa(alto-.30,.423,.38,tiza,true)
  cornisa(alto+.08,.537,.225,hueso)
  const bordeM=[[1.23,12],[1.23,2.92],[2.92,1.23],[12,1.23],[12,12]]
  const punto=(p,y)=>[p[0],y,p[1]]
  for(let i=0;i<5;i++){
    const j=(i+1)%5
    cara(punto(bordeM[i],alto+3.48),punto(bordeM[j],alto+3.48),punto(perfil[j],alto+.166),punto(perfil[i],alto+.166),[.249,.251,.27])
    if(i===0||i===2){
     const f=frente(perfil[i],perfil[j])
     for(let k=0;k<3;k++){
      let x=1.6+3.2*k
      f.caja(x-.694,x+.694,alto+.264,alto+2.35,-.81,.017,gris)
      f.panel(x-.621,x+.621,alto+.332,alto+2.328,.034,piedraF(3+k,3))
      f.caja(x-.789,x+.789,alto+2.32,alto+2.46,-.871,.098,marfil)
     }
    }
  }
  losa(bordeM,alto+3.48,gris)
  cupulaReloj(alto)
 }
 if(pos.concat(uv,uv2,tinte).some(n=>!Number.isFinite(n)))throw Error('Coordenada inválida')
 console.log('Modelo',tipo,'caras',pos.length/12)
 const datos=[Buffer.from(Uint32Array.of(pos.length/3).buffer),...[pos,uv,uv2,tinte].map(a=>Buffer.from(new Float32Array(a).buffer))]
 return datos
}
async function principal(){
 await materiales()
 const datos=[0,1,2,3].map(construir)
 fs.writeFileSync(path.join(out,'modelos.bin'),Buffer.concat(datos.flat()))
 fs.writeFileSync(path.join(out,'arquitectura.webp'),canvas.toBuffer('image/webp',95))
}
principal().catch(e=>{console.error(e);process.exitCode=1})
