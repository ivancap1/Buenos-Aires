"""Python 3 + NumPy. Invocado por ciudad.py con la misma carpeta dist."""
from pathlib import Path
from math import sin, cos, hypot, atan2, pi, ceil, floor
from collections import defaultdict, Counter
import struct, json, zlib, sys, random
import numpy as np

BASE=Path(__file__).resolve().parents[1]/'GodotBollini/datos'
SAL=BASE/'veredas'
SAL.mkdir(exist_ok=True,parents=True)
dist=Path(sys.argv[1])/'mapa'
roads=json.loads((dist/'buenos-aires.json').read_text())['roads']
widths=json.loads((dist/'anchos.json').read_text())
X,Z,radio=2451,1867,1664
N=2*radio
rng=random.Random(71584)
# Rojo = distancia firmada al cordón, verde = orientación del mosaico.
# El shader interpola la distancia entre muestras, sin pixelar las diagonales.
d=np.full((N,N),25,np.float32)
a=np.zeros((N,N),np.uint8)
tramos=[]
for i,s in enumerate(roads):
 if s[1]==3:continue
 r=widths.get(str(i),s[2])
 puntos=list(zip(s[6][::2],s[6][1::2]))
 for (x,z),(u,v) in zip(puntos,puntos[1:]):
  x-=X;z-=Z;u-=X;v-=Z
  largo=hypot(u-x,v-z)
  if largo<.01:continue
  dx,dz=(u-x)/largo,(v-z)/largo
  w=r+25
  x0=max(-radio,floor(min(x,u)-w));x1=min(radio,ceil(max(x,u)+w))
  z0=max(-radio,floor(min(z,v)-w));z1=min(radio,ceil(max(z,v)+w))
  if x0>=x1 or z0>=z1:continue
  xx=np.arange(x0,x1,dtype=np.float32)-x;zz=np.arange(z0,z1,dtype=np.float32)[:,None]-z
  t=np.clip(xx*dx+zz*dz,0,largo)
  m=np.sqrt((xx-dx*t)**2+(zz-dz*t)**2)-r
  idx=np.s_[z0+radio:z1+radio,x0+radio:x1+radio]
  ang=round(atan2(dz,dx)*170/pi)*3%255
  a[idx][m<d[idx]]=ang
  np.minimum(d[idx],m,out=d[idx])
  if largo>=15:tramos.append((x,z,dx,dz,largo,r))
a[d>=25]=0
a[d<-.9]=0
campo=np.empty((N,N,2),np.uint8)
campo[:,:,0]=np.clip(np.rint(128+d*25),0,255)
campo[:,:,1]=a
(SAL/'cordones.bin').write_bytes(zlib.compress(campo.tobytes(),6))
print('Tramos',len(tramos),flush=True)
# Excluir edificios, obras, kioscos, canteros y columnas antes de sortear los lugares.
with (BASE/'ciudad/barrio.bin').open('rb') as f:
 def read(fmt):return struct.unpack('<'+fmt,f.read(struct.calcsize('<'+fmt)))
 tiendas=[read('ff') for _ in range(read('I')[0])]
 _,n=read('II')
 ocupado=np.unpackbits(np.frombuffer(zlib.decompress(f.read(n)),dtype=np.uint8),bitorder='little').reshape(2*N,2*N)
 def reservar(x,z,r):
  i,j=round((x+radio)*2),round((z+radio)*2)
  if 0<=i<2*N and 0<=j<2*N:ocupado[max(j-r,0):j+r+1,max(i-r,0):i+r+1]=1
 for x,z in tiendas:reservar(x,z,5)
 cebras=[]
 for _ in range(read('I')[0]):
  i,j,col,cantidad,size=read('hhIII')
  for x,z,u,v,h,_,tipo,_ in struct.iter_unpack('<hhhhHHBB',zlib.decompress(f.read(size))):
   if tipo not in (20,23,40):continue
   x=x*.01+64*i;z=z*.01+64*j;u=u*.01+64*i;v=v*.01+64*j
   if tipo==40:cebras.append((x,z,u,v,h*.005))
   elif tipo==20:reservar((u+x)*.5,(v+z)*.5,3)
   else:reservar((u+x)*.5,(v+z)*.5,1)
sectores=defaultdict(list)
resumen=Counter()
def libre(x,z,r):
 i,j=round((x+radio)*2),round((z+radio)*2)
 return bool(not ocupado[j-r:j+r+1,i-r:i+r+1].any())
def dist(x,z):
 i,j=floor(x),floor(z)
 f,g=x-i,z-j
 i+=radio;j+=radio
 return float((1-f)*((1-g)*d[j,i]+g*d[j+1,i])+f*((1-g)*d[j,i+1]+g*d[j+1,i+1]))
def poner(x,z,angulo,modelo):
 i,j=floor(x/64),floor(z/64)
 sectores[i,j].append(struct.pack('<hhhB',round((x-i*64)*100),round((z-j*64)*100),round(angulo*10000),modelo))
 resumen[['vados','roturas','baches'][int(modelo>=8)+int(modelo>=20)]]+=1
for x,z,u,v,h in cebras:
 l=hypot(u-x,v-z)
 if not l:continue
 dx,dz=(u-x)/l,(v-z)/l
 for x0,z0,s in [(x,z,-1),(u,v,1)]:
  # Eje local -Z hacia la línea municipal, X paralelo a la calle.
  cx,cz=x0+h*dz,z0-h*dx
  ax,az=-s*dz,s*dx
  for avance in (.0,.48,-.48,.95,-.95,1.33,-1.33):
   px,pz=cx+ax*avance,cz+az*avance
   delta=-dist(px,pz)
   if abs(delta)>1.65:continue
   px+=s*dx*delta;pz+=s*dz*delta
   gx=dist(px+.46,pz)-dist(px-.46,pz)
   gz=dist(px,pz+.46)-dist(px,pz-.46)
   mag=hypot(gx,gz)
   if mag<.69 or s*(gx*dx+gz*dz)<.81*mag:continue
   tx,tz=-gz/mag,gx/mag
   k=dist(px,pz)
   px-=tz*k;pz+=tx*k
   if abs(dist(px,pz))>.12:continue
   if any(abs(dist(px+b*tx,pz+b*tz))>.4 for b in [-1.32,1.32]):continue
   mx,mz=px+tz*.95,pz-tx*.95
   if dist(mx,mz)<.64 or not all(libre(mx+tx*b+tz*t,mz+tz*b-tx*t,1) for b in (-.92,.0,.92) for t in (-.53,.53)):continue
   poner(px,pz,atan2(tz,tx),rng.randrange(8))
   reservar(mx,mz,4)
   break
 # No tapar las franjas de la senda con baches.
 for j in range(ceil(l)+1):reservar(x+h*dz+dx*j,z-h*dx+dz*j,3)
for x,z,dx,dz,l,r in tramos:
 for lado in (1,-1,0):
  largo=rng.uniform(5,26 if lado else 45)
  while largo<l-5:
   off=lado*(r+rng.uniform(.9,2.95)) if lado else r*rng.uniform(-.6,.6)
   px=x+dx*largo-dz*off;pz=z+dz*largo+dx*off
   largo+=rng.uniform(19,44) if lado else rng.uniform(38,78)
   if hypot(px-12.5,pz+4.3)>1500:continue
   if lado:
    ang=int(a[round(pz)+radio,round(px)+radio])*pi/510
    c,s=cos(ang),sin(ang)
    # Encajar las juntas de las losas levantadas con las del mosaico base.
    ax,az=round((px*c+pz*s)/.4)*.4,round((pz*c-px*s)/.4)*.4
    px,pz=ax*c-az*s,ax*s+az*c
    if dist(px,pz)<.84 or not libre(px,pz,1):continue
    poner(px,pz,ang,rng.randrange(8,20))
   elif dist(px,pz)<-1.2 and libre(px,pz,2):
    poner(px,pz,atan2(dz,dx),rng.randrange(20,28))
   else:continue
   reservar(px,pz,2)
with (SAL/'lugares.bin').open('wb') as f:
 for (x,z),lst in sorted(sectores.items()):
  f.write(struct.pack('<hhH',x,z,len(lst)))
  f.write(b''.join(lst))
print(dict(resumen))

# Los vados ya tienen su forma y posición definitivas.
from semaforos import corregir
corregir()
