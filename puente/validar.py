"""Control del espacio ocupado por la malla de los kioscos. Análisis de frentes y calzadas sobre el mapa que abre Godot."""
import numpy as np, zlib,sys,struct
from collections import Counter
from pathlib import Path
datos=Path(__file__).resolve().parents[1]/'GodotBollini/datos'
base=datos/'ciudad/barrio.bin'
muros_completos=[]
frentes=[]
sectores={}
with base.open('rb') as f:
 def leer(fmt):
  return struct.unpack('<'+fmt,f.read(struct.calcsize('<'+fmt)))
 tiendas=leer('I')[0]
 f.seek(8*tiendas,1)
 l,t=leer('II');f.seek(t,1)
 for _ in range(leer('I')[0]):
  i,j,col,n,t=leer('hhIII')
  raw=zlib.decompress(f.read(t))
  filas=np.frombuffer(raw,np.dtype([('ab','<i2',4),('h','<u2'),('b','<u2'),('tip','u1'),('s','u1')]))
  puntos=filas['ab'].astype('f8')*.01+[64*i,64*j]*2
  tip=filas['tip']
  for p in puntos[tip==22]:frentes.append(p)
  muros_completos.append(puntos[((tip>=1)&(tip<=13))|(tip==42)])
  muros=(tip>=1)&(tip<=13)&(filas['b']<240)&(filas['h']>110)
  if np.any(muros):sectores[i,j]=puntos[muros,:]
grupos=Counter()
choques=[]
for x,z,u,v in frentes:
 X,Z=(x+u)/2,(z+v)/2
 i,j=int(X//64),int(Z//64)
 muros=np.vstack([sectores[ii,jj] for ii in range(i-1,i+2) for jj in range(j-1,j+2) if (ii,jj) in sectores])
 D=np.hypot(x-u,z-v);c,s=(u-x)/D,(v-z)/D
 q=(muros.reshape(-1,2,2)-[X,Z])@np.array([[c,s],[s,-c]])
 a=q[:,0];delta=q[:,1]-a
 delta[abs(delta)<1.e-9]=1.e-9
 for centro,izq,der in [('acceso',-.27,.025),('mostrador',.025,.86),('fondo',.86,1.51)]:
  t0=([-D*.5+.055,izq]-a)/delta
  t1=([ D*.5-.055,der]-a)/delta
  toca=np.minimum(t0,t1).max(1).clip(0)<=np.maximum(t0,t1).min(1).clip(max=1)
  if toca.any():
   grupos[centro]+=1
   choques.append((centro,np.round([X,Z],3).tolist(),np.round(q[toca][0],3).tolist()))
print('Locales',len(frentes),'con muros atravesados',len(choques))
for t in choques[:5]:print(t)
assert len(frentes)==tiendas and not choques
campo=zlib.decompress((datos/'veredas/cordones.bin').read_bytes())
d=np.frombuffer(campo,np.uint8).reshape(3328,3328,2)[:,:,0].astype(float)*.04-5.12
def borde(x,z):
 i=np.floor(x).astype(int);j=np.floor(z).astype(int)
 a=x-i;b=z-j;i+=1664;j+=1664
 return (1-a)*((1-b)*d[j,i]+b*d[j+1,i])+a*((1-b)*d[j,i+1]+b*d[j+1,i+1])
paredes=np.vstack(muros_completos)
minimo=100
total=fallos=0
for p in np.array_split(paredes,64):
 x,z,u,v=p.T
 n=np.maximum(1,np.ceil(np.hypot(u-x,v-z)*3)).astype(int)+1
 i=np.repeat(np.arange(len(n)),n)
 a=(np.arange(n.sum())-(np.cumsum(n)-n)[i])/(n[i]-1)
 X=x[i]+(u-x)[i]*a;Z=z[i]+(v-z)[i]*a
 dentro=np.hypot(X-12.5,Z+4.3)<=1500.
 dist=borde(X[dentro],Z[dentro])
 if len(dist):
  minimo=min(minimo,float(dist.min()))
  total+=len(dist)
  fallos+=int((dist<0.).sum())
print('Muestras de muro',total,'sobre asfalto',fallos,'retiro mínimo',round(minimo,3),'m')
assert not fallos
