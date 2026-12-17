"""Selecciona frentes libres orientados a la calle. Ejecutar después de ciudad.py."""
from pathlib import Path
from math import hypot, floor, atan2
from struct import Struct
import zlib, random, numpy as np
from PIL import Image

DATOS = Path(__file__).resolve().parents[1]/'GodotBollini/datos'
carpeta=DATOS/'balcones'
carpeta.mkdir(exist_ok=True)
calle=np.asarray(Image.open(DATOS/'ciudad/calles.bin'))
f=(DATOS/'ciudad/barrio.bin').open('rb')
def leer(fmt):
    t=Struct('<'+fmt)
    return t.unpack(f.read(t.size))

f.seek(8*leer('I')[0],1)
tam,largo=leer('II')
pared=np.unpackbits(np.frombuffer(zlib.decompress(f.read(largo)),dtype=np.uint8),bitorder='little').reshape((6656,6656))
def afuera(x,z):
    return not pared[round(z*2)+3328,round(x*2)+3328]

def calzada(x,z):
    return calle[round(z)+1664,round(x)+1664]==80

def frente(x,z,nx,nz,radio):
    # La trasera cae en la construcción. Hacia afuera debe haber vereda
    # continua hasta el asfalto, sin invadir una ochava ni salir de la parcela.
    if afuera(x-.85*nx,z-.85*nz):return False
    for k in (-radio,0,radio):
        a,b=x+nz*k,z-nx*k
        for d in (.8,1.5):
            if not afuera(a+d*nx,b+d*nz) or calzada(a+d*nx,b+d*nz):return False
    for d in (2,3,4,5,6,7,8,9,10):
        a,b=x+d*nx,z+d*nz
        if not afuera(a,b):return False
        if calzada(a,b):return True
    return False
bloques=[]; murales=[]
for _ in range(leer('I')[0]):
    i,j,col,n,longitud=leer('hhIII')
    caras=list(Struct('<hhhhHHBB').iter_unpack(zlib.decompress(f.read(longitud))))
    for x,z,u,v,_,_,tipo,_ in caras[col:]:
        if tipo in (35,36):murales.append((64*i+(x+u)*.005,64*j+(z+v)*.005,hypot(u-x,v-z)*.005+2))
    bloques.append((i,j,caras[:col]))
f.close()
# Un registro por columna, con modelo de cada piso en cuatro bits.
# Los pisos superiores conservan la textura original por distancia.
sector=Struct('<hhH')
columna=Struct('<hhhHHHIB')
cantidad=np.zeros(9,dtype=int); totales=[]
with (carpeta/'frentes.bin').open('wb') as archivo:
    for i,j,caras in bloques:
        lote=[]
        for x,z,u,v,h,base,tipo,tono in caras:
            if base:continue
            if not 1<=tipo<=12 or h<671:continue
            dx,dz=u-x,v-z
            d=hypot(dx,dz)/100
            if d<2.82:continue
            plantas=round(h/330)
            alto=max(4.06,h*.01/plantas+.05)
            escala=(h*.01-alto)/(plantas-1)/3.34
            # La ménsula inferior debe quedar sobre los kioscos de 3,22 m.
            if alto-.731*escala<3.31:
                alto=3.32+.731*escala
                escala=(h*.01-alto)/(plantas-1)/3.34
            if escala<.72:continue
            n=max(1,round(d/3.44))
            paso=d/n
            if paso<2.67:n-=1;paso=d/n
            # Distribución estable, independiente del orden de carga de manzanas.
            azar=random.Random(f'{i}-{j}-{x}-{z}-{tipo}')
            clasico=tipo%4!=0
            for p in range(n):
                a=x*.01+(p+.5)*dx*.01/n; b=z*.01+(p+.5)*dz*.01/n
                X=a+64*i;Z=b+64*j
                if (X-12.5)**2+(Z+4.3)**2>1500**2:continue
                if any(hypot(X-m,Z-t)<r for m,t,r in murales):continue
                for lado in (1,-1):
                    nx,nz=lado*dz/(d*100),-lado*dx/(d*100)
                    if not frente(X,Z,nx,nz,paso*.42):continue
                    # Alternar ejes en fachadas anchas y dejar algunas sin vuelos.
                    if (n>=4 and p%3==1) or azar.random()<.16:break
                    modelos=0
                    for planta in range(min(5,plantas-1)):
                        k=azar.random()
                        if clasico:indice=azar.randrange(2) if k<.27 else azar.randrange(2,5) if k<.71 else 5
                        else:indice=6 if k<.31 else 7 if k<.70 else 8
                        modelos|=(indice+1)<<(4*planta)
                        cantidad[indice]+=1
                    lote.append(columna.pack(round(a*100),round(b*100),round(atan2(nx,nz)*10000),
                        round(alto*100),round(1000*min(1.38,paso/3.2)),round(1000*escala),modelos,tono))
                    break
        if lote:
            archivo.write(sector.pack(i,j,len(lote)))
            archivo.writelines(lote)
            totales.append(len(lote))
print('Frentes',sum(totales),'sectores',len(totales),'máx. por sector',max(totales))
print('Balcones',cantidad.sum(),'variantes',cantidad)
