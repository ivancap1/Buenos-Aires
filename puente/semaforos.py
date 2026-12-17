"""Ancla los semáforos en la vereda real después de resolver los cordones y los vados.
Se ejecuta durante la construcción del mapa. Conserva los cuatro registros de cada poste.
"""
from collections import defaultdict
from math import cos, sin, hypot, floor
from pathlib import Path
from struct import Struct, unpack
import zlib
import numpy as np
from PIL import Image

BASE = Path(__file__).resolve().parents[1] / 'GodotBollini/datos'
R, L = 1664, 64
N = 2 * R
CAB = Struct('<hhIII')
FILA = Struct('<hhhhHHBB')
VADO = Struct('<hhhB')

def leer(f, tipo):
    t = Struct('<' + tipo)
    return t.unpack(f.read(t.size))

def dist(campo, x, z):
    # El centro del texel (1664,1664) es (0,0) en ciudad_suelo.gdshader.
    i, j = np.floor(x).astype(int), np.floor(z).astype(int)
    a, b = x-i, z-j
    i += R
    j += R
    return (1-b)*((1-a)*campo[j,i]+a*campo[j,i+1])+b*((1-a)*campo[j+1,i]+a*campo[j+1,i+1])

class Obstaculos:
    def __init__(self):
        self.celdas = defaultdict(list)

    def reservar(self, x, z, r, tangente=(1.,0.), ancho=0., fondo=0.):
        # Segmento, disco o rectángulo orientado, con margen alrededor.
        d = r + ancho + fondo
        for i in range(floor((x-d)/8), floor((x+d)/8)+1):
            for j in range(floor((z-d)/8), floor((z+d)/8)+1):
                self.celdas[i,j].append((x,z,*tangente,ancho,fondo,r*r))

    def libre(self, x, z):
        for a,b,u,v,w,h,r2 in self.celdas.get((floor(x/8),floor(z/8)),()):
            dx,dz=x-a,z-b
            s=max(0.,abs(dx*u+dz*v)-w)
            t=max(0.,abs(dz*u-dx*v)-h)
            if s*s+t*t<r2:
                return False
        return True

def proteger_vados(obs):
    vertices = np.fromfile(BASE/'veredas/relieves.bin',dtype='<f4')
    cajas, pos = [], 0
    for _ in range(8):
        fin = pos+1+24*int(vertices[pos])
        p = vertices[pos+1:fin].reshape(-1,6)[:,[0,2]]
        cajas.append(((p.min(0)+p.max(0))/2, np.ptp(p,axis=0)/2))
        pos = fin
    with (BASE/'veredas/lugares.bin').open('rb') as f:
        while cab := f.read(6):
            i,j,n = unpack('<hhH',cab)
            for x,z,ang,m in VADO.iter_unpack(f.read(n*7)):
                if m>=8:
                    continue
                (a,b),(w,h) = cajas[m]
                u,v = cos(ang*.0001),sin(ang*.0001)
                obs.reservar(i*L+x*.01+a*u-b*v, j*L+z*.01+a*v+b*u, .32,(u,v),w,h)

def posiciones(archivo, obs):
    bloques, grupos = {}, []
    with archivo.open('rb') as f:
        tiendas, = leer(f,'I')
        for _ in range(tiendas):
            x,z = leer(f,'ff')
            obs.reservar(x,z,1.25)
        _,tam = leer(f,'II')
        casas=np.unpackbits(np.frombuffer(zlib.decompress(f.read(tam)),np.uint8),
                            bitorder='little').reshape(2*N,2*N)
        corte = f.tell()
        for _ in range(leer(f,'I')[0]):
            i,j,col,n,tam = CAB.unpack(f.read(CAB.size))
            filas=list(FILA.iter_unpack(zlib.decompress(f.read(tam))))
            assert len(filas)==n
            nuevas=[]
            bloques[i,j]=(col,nuevas)
            for k,fila in enumerate(filas):
                x,z,u,v,h,_,tipo,_=fila
                a,b=i*L+(x+u)*.005,j*L+(z+v)*.005
                if tipo in (37,38):
                    if [q[6] for q in filas[k-2:k+2]]!=[23,23,tipo,23] or k-2<col:
                        raise ValueError('Se esperaba un semáforo completo')
                    del nuevas[-2:]
                    grupos.append((a,b,i,j,filas[k-2:k+2]))
                elif tipo==23 and k and filas[k-1][6] in (37,38):
                    continue
                else:
                    nuevas.append(fila)
                    if tipo in (20,29):
                        obs.reservar(a,b,1.54 if tipo==20 else .85)
                    if tipo==40 or k<col:
                        d=hypot(u-x,v-z)
                        if d==0:
                            continue
                        ex,ez=(u-x)/d,(v-z)/d
                        r=h*.005 if tipo==40 else 0.
                        obs.reservar(a+r*ez,b-r*ex,.36 if tipo==40 else .58,(ex,ez),d*.005,r)
    return archivo.read_bytes()[:corte],casas,bloques,grupos

def candidatos(radio,paso):
    u,v = np.mgrid[-radio:radio+1:paso,-radio:radio+1:paso].reshape(2,-1)
    cerca = u*u+v*v<=radio*radio
    return u[cerca],v[cerca]

BUSQUEDA = [candidatos(600,15),candidatos(1450,25),candidatos(3000,25)]

def ubicar(grupo,obs,casas,calle,plano):
    x,z,_,_,filas=grupo
    a,b,u,v=filas[2][:4]
    ancho=hypot(u-a,v-b)
    nx,nz=(u-a)/ancho,(v-b)/ancho
    # El eje +X del modelo apunta a la vereda. El brazo vuela en sentido -X.
    modelo=0 if filas[2][4]==370 else max(0,filas[2][7]%5-2)
    alcance=(0.,3.24,2.67)[modelo]
    for cx,cz in BUSQUEDA:
        X,Z=x+cx*.01,z+cz*.01
        margen=dist(calle,X,Z)
        bien=(margen>=.55)&(margen<=1.38)
        if not bien.any():
            continue
        X,Z,margen=X[bien],Z[bien],margen[bien]
        idx=np.flatnonzero(bien)
        # El plano de navegación, más grueso, tampoco debe marcar calzada o agua.
        bien=plano[np.rint(Z+R).astype(int),np.rint(X+R).astype(int)]==0
        i,j=np.rint((X+R)*2).astype(int),np.rint((Z+R)*2).astype(int)
        for dx in (-1,0,1):
            for dz in (-1,0,1):
                bien &= casas[j+dz,i+dx]==0
        if not bien.any():
            continue
        X,Z,margen,idx=X[bien],Z[bien],margen[bien],idx[bien]
        # Priorizar la esquina propia, el costado de la senda y el mismo carril.
        normal=(X-x)*nx+(Z-z)*nz
        avance=(X-x)*nz-(Z-z)*nx
        largo=alcance or 2.65
        bajo_brazo=dist(calle,X-nx*largo,Z-nz*largo)
        costo=np.hypot(normal,1.06*avance)+1.65*np.abs(margen-.75)
        costo+=np.maximum(0.,-avance-1.45)*1.3+np.maximum(0.,-normal-2.)*1.0
        costo+=np.clip(bajo_brazo+.6,0.,2.)*(3. if modelo else 1.)
        # Un poste ya bien apoyado y libre no cambia de lugar al regenerar el mapa.
        costo[(cx[idx]==0)&(cz[idx]==0)]=-1.
        for k in np.argsort(costo,kind='stable'):
            if obs.libre(float(X[k]),float(Z[k])):
                return int(cx[idx[k]]),int(cz[idx[k]]),float(margen[k]),float(bajo_brazo[k])
    raise RuntimeError(f'No hay lugar seguro para la base de {(x,z)}')

def corregir():
    archivo=BASE/'ciudad/barrio.bin'
    campo=zlib.decompress((BASE/'veredas/cordones.bin').read_bytes())
    calle=np.frombuffer(campo,np.uint8).reshape(N,N,2)[:,:,0].astype('f')*.04-5.12
    plano=np.asarray(Image.open(BASE/'ciudad/calles.bin'))
    obs=Obstaculos()
    proteger_vados(obs)
    cab,casas,bloques,grupos=posiciones(archivo,obs)
    # Reservar antes los postes ya bien situados en los cruces más apretados.
    cambios=[]
    modificado=False
    for grupo in sorted(grupos,key=lambda g:abs(dist(calle,g[0],g[1])-.75)):
        x,z,i,j,filas=grupo
        dx,dz,margen,voladizo=ubicar(grupo,obs,casas,calle,plano)
        a,b=x+.01*dx,z+.01*dz
        obs.reservar(a,b,1.5)
        k,l=floor(a/L),floor(b/L)
        destino=bloques.setdefault((k,l),(0,[]))[1]
        sx,sz=dx+(i-k)*L*100,dz+(j-l)*L*100
        # Un brazo que sobrevolaría la vereda se sustituye por el modelo de 3,70 m.
        # La fase y la orientación del cabezal son independientes de la altura.
        largo=filas[2][7]%5>2 and filas[2][4]!=370 and voladizo<=-.24
        if dx or dz or (not largo and filas[2][4]!=370):
            modificado=True
        for p,q,u,v,h,y,tipo,fase in filas:
            if tipo in (37,38) and not largo:
                h=370
            destino.append((p+sx,q+sz,u+sx,v+sz,h,y,tipo,fase))
        cambios.append((x,z,a,b,margen,voladizo,largo))
    if not modificado:
        return cambios
    tmp=archivo.with_suffix('.tmp')
    with tmp.open('wb') as f:
        f.write(cab)
        f.write(Struct('<I').pack(len(bloques)))
        for (i,j),(col,filas) in sorted(bloques.items()):
            bruto=zlib.compress(b''.join(FILA.pack(*r) for r in filas),5)
            f.write(CAB.pack(i,j,col,len(filas),len(bruto)))
            f.write(bruto)
    tmp.replace(archivo)
    print('Semáforos',len(grupos),'retiro mínimo en metros',round(min(t[4] for t in cambios),3))
    return cambios

if __name__=='__main__':
    corregir()
