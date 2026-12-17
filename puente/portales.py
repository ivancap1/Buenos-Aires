"""Colocación de zaguanes sobre frentes residenciales. Requiere ciudad.py y el mapa de v32."""
from collections import defaultdict,Counter
from math import hypot, floor, ceil, atan2
from struct import Struct
from pathlib import Path
import json, zlib, sys
import numpy as np

BASE=Path(__file__).resolve().parents[1]/'GodotBollini/datos'
CARPETA=BASE/'portales'
CARPETA.mkdir(exist_ok=True)
CENTRO=(12.5,-4.3)
R=1664
D=2*R
radio2=1500**2
campo=np.frombuffer(zlib.decompress((BASE/'veredas/cordones.bin').read_bytes()),np.uint8).reshape(D,D,2)[:,:,0]
obstaculos=defaultdict(list)
direcciones=defaultdict(list)

def acera(x,z):
    return campo[round(z)+R,round(x)+R]>=128+19

def reservar(x,z,tx,tz,ancho,espesor):
    # Centro y semiancho del segmento, con proyección lateral.
    radio=ancho+espesor+5.0
    for i in range(floor((x-radio)/16),floor((x+radio)/16)+1):
        for j in range(floor((z-radio)/16),floor((z+radio)/16)+1):
            obstaculos[i,j].append((x,z,tx,tz,ancho,espesor))

def libre(x,z,nx,nz,semi):
    # Descartar por separación de ejes, incluida una tolerancia para jambas.
    for a,b,tx,tz,w,h in obstaculos[floor(x/16),floor(z/16)]:
        ax,az=x-a,z-b
        p=abs(nx*tx+nz*tz)
        q=abs(nx*tz-nz*tx)
        if abs(ax*nx+az*nz)>.47+w*p+h*q:continue
        if abs(ax*nz-az*nx)>semi+w*q+h*p:continue
        if abs(ax*tx+az*tz)>w+semi*q+.47*p:continue
        if abs(ax*tz-az*tx)>h+semi*p+.47*q:continue
        return False
    return True

def ocupado(x,z):
    return pared[round(z*2)+D,round(x*2)+D]!=0

def frente(x,z,nx,nz,semi):
    # La base apoya en parcela y la puerta abre sobre espacio transitable.
    if not ocupado(x-.7*nx,z-.7*nz):return False
    for u in (0.,-semi,semi,-semi*.58,semi*.58):
        a=x+u*nz; b=z-u*nx
        if not acera(a,b):return False
        if not ocupado(a-.53*nx,b-.53*nz):return False
        for t in (.79,1.22):
            if ocupado(a+nx*t,b+nz*t):return False
    for t in (1.7,2.2,2.9,3.6,4.4,5.5,6.5,8.,9.5):
        a=x+nx*t; b=z+nz*t
        if ocupado(a,b):return False
        if campo[round(b)+R,round(a)+R]<=128-5:
            return libre(x+.21*nx,z+.21*nz,nx,nz,semi)
    return False

def direccion(x,z,nx,nz,semilla):
    opcion=None
    for a,b,u,v,longitud,n,m,nombre in direcciones[floor(x/32),floor(z/32)]:
        pos=min(longitud,max(0,(x-a)*u+(z-b)*v))
        dx=x-a-pos*u;dz=z-b-pos*v
        distancia=hypot(dx,dz)
        if distancia>22 or dx*nx+dz*nz>-.5:continue
        costo=distancia+12*abs(nx*u+nz*v)
        numero=round((n+(m-n)*(pos/longitud))*.5)*2+int(dx*v-dz*u>0)
        if opcion is None or costo<opcion[0]:
            opcion=costo,nombre,max(1,min(9999,numero))
    if opcion is not None:return opcion[1:]
    return '',1000+(semilla%3000)

mapa=Path(sys.argv[1])/'mapa/buenos-aires.json'
for nombre,tipo,_,_,n,m,p,*otros in json.loads(mapa.read_text())['roads']:
    if tipo==3 or not nombre or not n or not m:continue
    a,b=p[0]-2451,p[1]-1867
    c,d=p[-2]-2451,p[-1]-1867
    l=hypot(c-a,d-b)
    if l<1:continue
    for i in range(floor((min(a,c)-22)/32),floor((max(a,c)+22)/32)+1):
        for j in range(floor((min(b,d)-22)/32),floor((max(b,d)+22)/32)+1):
            direcciones[i,j].append((a,b,(c-a)/l,(d-b)/l,l,n,m,nombre))

muros=[]
with (BASE/'ciudad/barrio.bin').open('rb') as f:
    def leer(fmt):
        t=Struct('<'+fmt)
        return t.unpack(f.read(t.size))
    for _ in range(leer('I')[0]):
        x,z=leer('ff')
        reservar(x,z,1,0,.75,.75)
    tam,n=leer('II')
    pared=np.unpackbits(np.frombuffer(zlib.decompress(f.read(n)),np.uint8),bitorder='little').reshape(2*D,2*D)
    for _ in range(leer('I')[0]):
        i,j,col,n,tam=leer('hhIII')
        for k,(x,z,u,v,h,base,tipo,tono) in enumerate(Struct('<hhhhHHBB').iter_unpack(zlib.decompress(f.read(tam)))):
            if k<col and 6<=tipo<=12 and h>=320 and base==0:
                muros.append((i,j,x,z,u,v,h,tipo,tono))
            if tipo not in (20,22,24,28,29,31,32,33,35,36,37,38):continue
            a,b=64*i+(x+u)*.005,64*j+(z+v)*.005
            l=hypot(u-x,v-z)
            if tipo in (20,29,37,38):
                semiancho=1.22 if tipo==20 else .43
                reservar(a,b,1.,0.,semiancho,semiancho)
            elif l>0:
                reservar(a,b,(u-x)/l,(v-z)/l,l*.005+.46,.80 if tipo==22 else .46)

sectores=defaultdict(list)
recuento=Counter()
ejemplos=defaultdict(list)
registro=Struct('<hhhHHHBB')
for i,j,x,z,u,v,h,tipo,tono in muros:
    l=hypot(u-x,v-z)
    if l<328:continue
    # Respetar el mismo número de módulos que calcula ciudad.gd para las UV.
    n=max(1,floor(l/680+.5))
    paso=l*.01/n
    ancho=min(paso-.19,8.6)
    radio=ancho*.5
    for k in range(n):
        a=64*i+x*.01+(k+.5)*(u-x)*.01/n
        b=64*j+z*.01+(k+.5)*(v-z)*.01/n
        if hypot(a-CENTRO[0],b-CENTRO[1])+radio>1500:continue
        for lado in (1,-1):
            nx=lado*(v-z)/l
            nz=lado*(x-u)/l
            if not frente(a,b,nx,nz,radio):continue
            clave=zlib.crc32(Struct('<hhhhh').pack(i,j,x,z,k))
            modelo=clave%5
            if ancho<3.72 and modelo==3:modelo=2
            chico=ancho<5.58
            alto=min(3.81,h*.01-.085)
            if h<671:alto=min(alto,h*.01/max(1,floor(h/330+.5))-.025)
            if alto<2.97:break
            calle,numero=direccion(a,b,nx,nz,clave)
            escala=ancho/(4.32 if chico else 6.8)
            giro=atan2(nx,nz)
            sectores[i,j].append(registro.pack(round((a-64*i)*100),round((b-64*j)*100),
                     round(giro*10000),round(escala*1000),round(alto*1000/3.76),
                     numero,modelo+5*chico,tono))
            reservar(a+.2*nx,b+.2*nz,nz,-nx,radio+.025,.38)
            recuento[modelo]+=1
            ejemplos[modelo].append((round(hypot(a-203,b-251)),calle,numero,
                                     round(a,2),round(b,2),round(nx,4),round(nz,4),round(ancho,2)))
            break

with (CARPETA/'situacion.bin').open('wb') as f:
    for (i,j),lote in sorted(sectores.items()):
        f.write(Struct('<hhH').pack(i,j,len(lote)))
        f.write(b''.join(lote))
print('Portales',sum(recuento.values()),'sectores',len(sectores),'modelos',sorted(recuento.items()))
for id in sorted(ejemplos):
    print(id, sorted(ejemplos[id])[:2])
