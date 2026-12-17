"""Genera sectores a partir del catastro de Vivir su vida. Python 3, NumPy y Pillow."""
from pathlib import Path
from collections import defaultdict
from math import hypot, floor, cos, sin, ceil, pi
import sys, json, re, zlib, struct, shutil, random, subprocess
import numpy as np
from PIL import Image, ImageDraw
DIST=Path(sys.argv[1])
SAL=Path(__file__).resolve().parents[1]/'GodotBollini/datos/ciudad'
SAL.mkdir(exist_ok=True,parents=True)
# Las dimensiones, origen y unidades deben coincidir en ciudad.gd.
L, R, X, Z=64, 1664, 2451, 1867
N=2*R
def leer(k):return json.loads((DIST/'mapa'/(k+'.json')).read_text())
def lista(k,name):return json.loads((DIST/(k+'.js')).read_text().split('const '+name+'=')[1].split('\n]')[0]+'\n]')
def par(v):return [(round(x-X,2),round(z-Z,2)) for x,z in zip(v[::2],v[1::2])]
def puntos(p,r=1):return [(round((x+R)*r),round((z+R)*r)) for x,z in p]
ciudad=leer('buenos-aires')
kioscos=leer('kioscos')
anchos=leer('anchos')
baldios={p['id']:p for p in lista('solares','solaresBA')}
obras=lista('cuadras','cortesDeCalle')
if not (SAL/"medianeras.webp").exists():Image.open(DIST/"assets/medianeras.png").save(SAL/"medianeras.webp",quality=94,method=6)
for nombre in ['casas','altos','locales','pisos','platano','kiosco-barrial','asfalto-porteno','aviso-0','aviso-2','aviso-3']:
 if not (SAL/(nombre+'.webp')).exists():shutil.copyfile(DIST/'assets'/(nombre+'.webp'),SAL/(nombre+'.webp'))
# Planta del suelo y ocupación peatonal independiente.
plano=Image.new('L',(N,N),0)
g=ImageDraw.Draw(plano)
for ring in ciudad['moreGreen']+[i[2] for i in ciudad['parks']]:g.polygon(puntos(par(ring[0])),fill=160)
for ring in ciudad['rio']+leer('osm')['water']:g.polygon(puntos(par(ring[0])),fill=240)
red=[]
for i,s in enumerate(ciudad['roads']):
 if s[1]==3:continue
 p=par(s[6])
 if not any(max(abs(x),abs(z))<R+80 for x,z in p):continue
 r=anchos.get(str(i),s[2])
 red.append((p,r))
 g.line(puntos(p),fill=0,width=round(r*2+6.5),joint='curve')
for p,r in red:
 g.line(puntos(p),fill=80,width=round(r*2+.42),joint='curve')
 for x,z in p[0],p[-1]:g.ellipse((round(x+R-r),round(z+R-r),round(x+R+r),round(z+R+r)),fill=80)
plano.save(SAL/'calles.bin',format='PNG')
mascara=Image.new('L',(2*N,2*N))
t=ImageDraw.Draw(mascara)
# No sombrear dos veces una pared compartida por parcelas contiguas.
sectores=defaultdict(lambda:[[],[]])
contados=set()
def muro(a,b,h,tipo,solido=True,pie=0,tono=None):
 x,z=a;u,v=b
 d=hypot(u-x,v-z)
 if d<.015:return
 if max(abs(x+u),abs(z+v))>2*(R-2):return
 if d>48:
  medio=((x+u)*.5,(z+v)*.5)
  muro(a,medio,h,tipo,solido,pie,tono);muro(medio,b,h,tipo,solido,pie,tono)
  return
 i=floor((x+u)*.5/L);j=floor((z+v)*.5/L)
 if tono==None:tono=round(183+57*abs(.83*(v-z)-.56*(u-x))/d)
 # cm por encima del piso. XZ en cm relativos al centro del sector.
 sectores[i,j][0 if solido else 1].append((round(100*(x-i*L)),round(100*(z-j*L)),round(100*(u-i*L)),round(100*(v-j*L)),round(min(255,h)*100),round(pie*100),tipo,tono))
v=np.fromfile(DIST/'mapa/volumenes.bin',dtype='<u2').tolist()
i=0
edificios=[]
while i<len(v):
 id=i;n,h=v[i:i+2];i+=2+n*2
 if not h or n<3 or (v[id+2]-24635)**2+(v[id+3]-18627)**2>16650**2:continue
 p=par([u*.1 for u in v[id+2:i]])
 t.polygon(puntos(p,2),fill=min(h,254))
 edificios.append((id,p,max(3.25,h*.1)))
print('Huellas',len(edificios),flush=True)
altura=mascara.load()
def hmap(x,z):
 i,j=round((x+R)*2),round((z+R)*2)
 return altura[i,j] if 0<=i<N*2 and 0<=j<N*2 else 0
def piso(x,z):
 i,j=round(x+R),round(z+R)
 return plano.getpixel((i,j)) if 0<=i<N and 0<=j<N else -1
for id,pol,h in edificios:
 estilo=1+((id*15731>>4)%12)
 if id in baldios:estilo=31+(id%3);h=3.0
 for a,b in zip(pol,pol[1:]+pol[:1]):
  x,z=a;u,v=b;dx,dz=u-x,v-z
  l=hypot(dx,dz)
  if l<.08:continue
  e=(a,b) if a<b else (b,a)
  if e in contados:continue
  cx,cz=(x+u)*.5,(z+v)*.5
  if piso(cx,cz)==80 and l<10:continue
  nx,nz=dz/l,-dx/l
  # Conservamos bordes de cubierta por encima de los otros edificios.
  ok=0
  for f in [.5,.03,.97] if l>=1.8 else [.5]:
   ix=x+f*dx;iz=z+f*dz
   menor=min(hmap(ix+nx*.9,iz+nz*.9),hmap(ix-nx*.9,iz-nz*.9))
   if menor==0:ok=2;break
   if menor<min(h*10-2,254):ok=1
  if not ok and id not in baldios and l<10:continue
  contados.add(e)
  if id in baldios:
   q=baldios[id]
   if dx*q['dx']+dz*q['dz']<0:a,b=b,a
  muro(a,b,h,estilo,ok==2 or l>=10 or id in baldios)
print('Paredes',len(contados),flush=True)
# Los puestos se orientan según la normal real de cada local.
atencion=[]
for q in kioscos:
 _,x,z,nx,nz,d,_,chico=q[:8]
 x-=X;z-=Z
 ancho=1.48 if chico else 1.92
 atencion.append((x+nx*d,z+nz*d))
 x+=.06*nx;z+=.06*nz
 muro((x-nz*ancho,z+nx*ancho),(x+nz*ancho,z-nx*ancho),3.22,22,True,0,255)
for q in obras:
 x,z=q['x']-X,q['z']-Z
 k=q['ancho']-.22
 def local(u,v):return (x+q['dx']*u-q['dz']*v,z+q['dz']*u+q['dx']*v)
 pc=[local(-11.94,-k),local(-11.94,k),local(11.94,k),local(11.94,-k)]
 t.polygon(puntos(pc,2),fill=22)
 for a,b in zip(pc,pc[1:]+pc[:1]):muro(a,b,1.25,24,True)
 # Cajón central de obra, barreras y cabina amarilla.
 for u,z0,l,w,altura_m in [(-3,-1.1,2.4,1.1,1.24),(-2.1,-1.1,1.1,.87,2.64),(5,1.5,1.15,.64,1.10)]:
  pc=[local(u-l,z0-w),local(u+l,z0-w),local(u+l,z0+w),local(u-l,z0+w)]
  for a,b in zip(pc,pc[1:]+pc[:1]):muro(a,b,altura_m,28,False)
# Árboles y faroles alineados a la tangente de la vereda.
rng=random.Random(2478)
reservados=set()
def arbol(x,z,poste=False):
 k=(round(x/4),round(z/4))
 if k in reservados or max(abs(x),abs(z))>=R-4:return
 if any((q['x']-X-x)**2+(q['z']-Z-z)**2<4.6**2 for q in baldios.values()):return
 if hmap(x,z) or piso(x,z) not in [0,160]:return
 if any((px-x)**2+(pz-z)**2<3.5**2 for px,pz in tienda[k[0]//4,k[1]//4]):return
 reservados.add(k)
 if poste:
  for a,b in [(.06,0),(0,.06)]:
   muro((x-a,z-b),(x+a,z+b),5.1,23,False)
   muro((x-3*a,z-3*b),(x+3*a,z+3*b),5.42,29,False,4.92)
 else:
  h=rng.uniform(6.7,11.95);angulo=rng.random()*pi
  for g0 in [angulo,angulo+pi/2]:
   a=cos(g0)*h*.39;b=sin(g0)*h*.39
   muro((x-a,z-b),(x+a,z+b),h,20,False,0,225)
tienda=defaultdict(list)
for px,pz in atencion:
 for i in range(floor(px/16)-1,floor(px/16)+2):
  for j in range(floor(pz/16)-1,floor(pz/16)+2):tienda[i,j].append((px,pz))
for p,r in red:
 for a,b in zip(p,p[1:]):
  x,z=a;u,v=b;l=hypot(u-x,v-z)
  if l<9:continue
  dx,dz=(u-x)/l,(v-z)/l
  for lado in [-1,1]:
   t0=6+rng.uniform(1,8)
   j=rng.randrange(3)
   while t0<l-4:
    arbol(x+t0*dx+lado*(r+1.27)*dz,z+t0*dz-lado*(r+1.27)*dx,j%3==0)
    j+=1;t0+=rng.uniform(10,17)
for _ in range(8000):
 x,z=rng.uniform(-R,R),rng.uniform(-R,R)
 if piso(x,z)==160:arbol(x,z)
# Dos murales estáticos en las medianeras de Peña y French.
for q in lista('cuadras','pinturasDelBarrio'):
 nx,nz=q['nx'],q['nz']
 x,z=q['x']-X+nx*.08,q['z']-Z+nz*.08
 w=q['ancho']*.5
 muro((x-nz*w,z+nx*w),(x+nz*w,z-nx*w),q['h']-.55,35 if q['anio']==1986 else 36,False,q['bajo'])
# Anclajes tentativos. veredas.py resuelve el borde real y semaforos.py
# coloca cada pie sobre las baldosas después de reservar sendas y vados.
# La fase es común a todos los postes de una misma intersección.
tramos=defaultdict(list)
for p,r in red:
 for (x,z),(a,b) in zip(p,p[1:]):
  m=hypot(a-x,b-z)
  if m<1:continue
  for j in range(floor((min(z,b)-22)/64),floor((max(z,b)+22)/64)+1):
   for i in range(floor((min(x,a)-22)/64),floor((max(x,a)+22)/64)+1):
    tramos[i,j].append((x,z,(a-x)/m,(b-z)/m,m,r))
cruces=0
for k,(px,pz,*_) in enumerate(ciudad['lights']):
 x,z=px-X,pz-Z
 if hypot(x-12.5,z+4.3)>1560:continue
 ejes=[]
 for ax,az,dx,dz,m,r in tramos[floor(x/64),floor(z/64)]:
  d=min(m,max(0,(x-ax)*dx+(z-az)*dz))
  l=hypot(ax+dx*d-x,az+dz*d-z)
  if l<19:ejes.append((l,dx,dz,r))
 if not ejes:continue
 cruces+=1
 ejes.sort()
 _,dx,dz,r=ejes[0]
 ejes=[ejes[0]]+[(l,u,v,w) for l,u,v,w in ejes if abs(u*dx+v*dz)<.52][:1]
 for eje,(_,a,b,r) in enumerate(ejes):
  otro=ejes[1-eje][3] if len(ejes)==2 else 5.4
  for lado in [-1,1]:
   dx,dz=lado*a,lado*b
   u=x+dx*(otro+1.7)-dz*(r+.7)
   v=z+dz*(otro+1.7)+dx*(r+.7)
   if hmap(u,v)==0:
    for i,j in [(.06,0),(0,.06)]:muro((u-i,v-j),(u+i,v+j),3.15,23,False)
    muro((u+dz*.23,v-dx*.23),(u-dz*.23,v+dx*.23),4.32,37+eje,False,3.1,(k*67)%255)
    muro((u+dx*.143,v+dz*.143),(u-dx*.143,v-dz*.143),4.34,23,False,3.1)
   p0=(x+dx*(otro+1.3),z+dz*(otro+1.3))
   # Banda horizontal a ras del asfalto, con pintura envejecida.
   a0=(p0[0]+dz*(r-.27),p0[1]-dx*(r-.27))
   b0=(p0[0]-dz*(r-.27),p0[1]+dx*(r-.27))
   muro(a0,b0,2.4,40,False,0,212)
print('Cruces',cruces,flush=True)
datos=np.asarray(mascara)>0
bits=np.packbits(datos.reshape(-1),bitorder='little').tobytes()
destino=SAL/'barrio.tmp'
with destino.open('wb') as f:
 def pack(fmt,*vals):f.write(struct.pack('<'+fmt,*vals))
 pack('I',len(atencion))
 for p in atencion:pack('ff',*p)
 mask=zlib.compress(bits,7)
 pack('II',len(bits),len(mask));f.write(mask)
 pack('I',len(sectores))
 for (i,j),(muros,extras) in sorted(sectores.items()):
  filas=muros+extras
  bruto=b''.join(struct.pack('<hhhhHHBB',*r) for r in filas)
  datos=zlib.compress(bruto,5)
  pack('hhIII',i,j,len(muros),len(filas),len(datos))
  f.write(datos)
destino=destino.replace(SAL/'barrio.bin')
print('Kioscos',len(atencion),'arboles y faroles',len(reservados),'sectores',len(sectores),'bytes',destino.stat().st_size,flush=True)

# Reconstruir en conjunto para que la posición de los postes coincida siempre
# con el campo de distancias del material de piso que se carga en Godot.
# Las puertas y balcones siempre se ubican después de cerrar las manzanas
# y recortar los locales, para que ningún portal tape una vidriera.
for etapa in ('veredas.py','manzanas.py','balcones.py','portales.py','patina.py'):
 subprocess.run([sys.executable, str(Path(__file__).with_name(etapa)), str(DIST)], check=True)
