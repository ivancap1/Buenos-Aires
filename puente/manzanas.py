"""Correcciones urbanas de la versión 0.4. Se ejecuta después de veredas.py.
Todas las coordenadas se guardan respecto del mismo origen que en ciudad.py.
"""
import math, sys, struct, json, zlib, random
from math import cos, sin, atan2, hypot, floor, ceil
from pathlib import Path
from collections import Counter,defaultdict
import numpy as np
from PIL import Image,ImageDraw

BASE=Path(__file__).resolve().parents[1]/'GodotBollini/datos'
DIST=Path(sys.argv[1])
C=BASE/'ciudad'
N,R,L=3328,1664,64
centro=np.array([12.5,-4.3])
O=np.array([2451.,1867.])
def leer(k):return json.loads((DIST/'mapa'/(k+'.json')).read_text())
def lista(k,name):return json.loads((DIST/(k+'.js')).read_text().split('const '+name+'=')[1].split('\n]')[0]+'\n]')
ba=leer('buenos-aires')
obras=lista('cuadras','cortesDeCalle')
solares=lista('solares','solaresBA')
baldios={s['id'] for s in solares}
kk=leer('kioscos')
plano=np.asarray(Image.open(C/'calles.bin'))
d=np.frombuffer(zlib.decompress((BASE/'veredas/cordones.bin').read_bytes()),'u1').reshape(N,N,2)[:,:,0].astype('f')*.04-5.12
def margen(x,z):
    i=np.floor(x).astype(int);j=np.floor(z).astype(int)
    a=x-i;b=z-j;i+=R;j+=R
    return (1-a)*((1-b)*d[j,i]+b*d[j+1,i])+a*((1-b)*d[j,i+1]+b*d[j+1,i+1])
def distancia(x,z):return hypot(x-12.5,z+4.3)
def celda(x,z):return (floor(x/64),floor(z/64))
def pintar(g,p,valor=255):
    g.polygon([(round(2*(x+R)),round(2*(z+R))) for x,z in p],fill=valor)
def poligono(v):return np.array(v).reshape(-1,2)-O
def normal(v):return v/np.linalg.norm(v)

def tramo_interior(x,z,u,w):
    # Intersección del segmento con la circunferencia jugable. El punto
    # medio solo no alcanza cuando una pared empieza fuera del mapa.
    dx,dz=u-x,w-z
    a=dx*dx+dz*dz
    x-=12.5;z+=4.3
    c=x*x+z*z-1500**2
    if c<=0 and (x+dx)**2+(z+dz)**2<=1500**2:return (0.,1.)
    if not a:return None
    b=x*dx+z*dz
    disc=b*b-a*c
    if disc<=0:return None
    t=math.sqrt(disc)
    ini,fin=max(0.,(-b-t)/a),min(1.,(-b+t)/a)
    return (ini,fin) if ini<fin else None

record=struct.Struct('<hhhhHHBB')
cab=struct.Struct('<hhIII')
secciones=defaultdict(lambda:[[],[]])
elementos=[]
with (C/'barrio.bin').open('rb') as f:
    def tomar(fmt):
        t=struct.Struct('<'+fmt);return t.unpack(f.read(t.size))
    tiendas=[tomar('ff') for _ in range(tomar('I')[0])]
    n,largo=tomar('II')
    ocupado=np.unpackbits(np.frombuffer(zlib.decompress(f.read(largo)),np.uint8),bitorder='little').reshape(N*2,N*2)
    for _ in range(tomar('I')[0]):
        i,j,col,n,t=cab.unpack(f.read(cab.size))
        for m,r in enumerate(record.iter_unpack(zlib.decompress(f.read(t)))):
            a,b,c,e,h,l,tipo,_=r
            x,z=64*i+(a+c)*.005,64*j+(b+e)*.005
            if tipo==42:
                raise ValueError("Mapa ya remodelado. Ejecutar ciudad.py para partir de las parcelas originales.")
            if tipo<=12:
                parte=tramo_interior(64*i+a*.01,64*j+b*.01,64*i+c*.01,64*j+e*.01)
                if parte:
                    for s,t1 in ((0.,parte[0]),(parte[1],1.)):
                        if t1-s<.0001:continue
                        # Una fracción de centímetro de tolerancia para que
                        # el redondeo a enteros no la vuelva a meter al radio.
                        dif=.8/max(hypot(c-a,e-b),1.)
                        if s>0:s+=dif
                        if t1<1:t1-=dif
                        if t1<=s:continue
                        par=(round(a+s*(c-a)),round(b+s*(e-b)),round(a+t1*(c-a)),round(b+t1*(e-b)))
                        if par[:2]!=par[2:]:
                            secciones[i,j][int(m>=col)].append((*par,*r[4:]))
                    continue
            secciones[i,j][int(m>=col)].append(r)
            if tipo in (20,29,37,38):elementos.append((x,z))
    assert f.tell()==f.seek(0,2)
del f

# Proteger espacios públicos y suelos especiales. Los espacios de la cartografía
# original no se tratan como lotes sin edificar aunque falte un volumen.
libre=Image.new("L",(2*N,2*N))
g=ImageDraw.Draw(libre)
for r in ba['moreGreen']+[p[2] for p in ba['parks']]+ba['rio']+leer('osm')['water']:
    if r and len(r[0])>=6:pintar(g,poligono(r[0]))
for r in ba['rail']:
    a=poligono(r)
    g.line([tuple(p) for p in np.rint((a+R)*2).astype(int)],fill=255,width=28)
for x,z in elementos+tiendas:
    i,j=round((x+R)*2),round((z+R)*2)
    g.rectangle((i-2,j-2,i+2,j+2),fill=255)
for s in solares:pintar(g,poligono(s['v']))
for q in kk:
    x,z=2*(np.array(q[1:3])-O+R)
    g.ellipse((x-12,z-12,x+12,z+12),fill=255)
for s in lista('cuadras','pinturasDelBarrio'):
    x,z=2*(np.array([s['x'],s['z']])-O+R)
    a=s['ancho']+8
    g.rectangle((x-a,z-a,x+a,z+a),fill=255)
for a,b,name,*_ in ba['poi']:
    if 'Cementerio' in name or 'Hospital' in name:
        x,z=2*(np.array([a,b])-O+R)
        radio=325 if 'Cementerio' in name else 155
        g.ellipse((x-radio,z-radio,x+radio,z+radio),fill=255)
prohibido=np.array(libre)
del g,libre
bloques=[]
for num,anillos in enumerate(ba['blocks']):
    p=poligono(anillos[0])
    if np.linalg.norm(p-centro,axis=1).min()>1488:continue
    if np.ptp(p,axis=0).max()>310:continue
    area=np.sum(p[:,0]*np.roll(p[:,1],-1)-p[:,1]*np.roll(p[:,0],-1))*.5
    if area<0:p=p[::-1]
    if not 1300<abs(area)<31500:continue
    bloques.append((num,p))

def puntos_lote(a,u,v,w,h):
    return [a,a+u*w,a+u*w+v*h,a+v*h]
def encaja(a,u,v,w,h,extra=.0):
    # Barrido de todas las celdas de medio metro que caen en la huella.
    ar=np.array(puntos_lote(a,u,v,w,h))
    if np.linalg.norm(ar-centro,axis=1).max()>1499:return False
    i,j=np.floor(2*(ar.min(0)-extra)).astype(int)
    x,z=np.ceil(2*(ar.max(0)+extra)).astype(int)
    X=np.arange(i,x+1)*.5-a[0]
    Z=np.arange(j,z+1)[:,None]*.5-a[1]
    interior=(abs(X*u[0]+Z*u[1]-w*.5)<=w*.5+extra)&(abs(X*v[0]+Z*v[1]-h*.5)<=h*.5+extra)
    return not np.any(prohibido[j+N:z+N+1,i+N:x+N+1][interior])
def reservar(p):
    bb=np.asarray(p)
    lo=np.floor((bb.min(0)+R)*2).astype(int)-1
    hi=np.ceil((bb.max(0)+R)*2).astype(int)+2
    im=Image.new('L',tuple(hi-lo))
    ImageDraw.Draw(im).polygon([tuple(q) for q in np.rint((bb+R)*2-lo).astype(int)],fill=1)
    prohibido[lo[1]:hi[1],lo[0]:hi[0]] |= np.asarray(im)
def frente_limpio(a,u,v,w,h):
    s=np.linspace(0,w,ceil(w)+1)
    q=a[:,None]+u[:,None]*s
    d1=margen(*q)
    if d1.min()<2.72 or d1.max()>5.1 or d1.mean()>4.65:return False
    o=q-v[:,None]*2.
    if (margen(*o)-d1).mean()>-1.14:return False
    return not np.any(ocupado[tuple(np.rint((o[::-1]+R)*2).astype(int))])
esquinas=[]
giro=np.array([[0,-1],[1,0]])
mov=np.array([(x,y) for x in np.arange(-3.75,7.6,.5) for y in np.arange(-3.75,7.6,.5)]).T
for num,p in bloques:
    for j,a in enumerate(p):
        b=p[(j+1)%len(p)]-a;c=p[j-1]-a
        if min(np.linalg.norm(b),np.linalg.norm(c))<16:continue
        u=normal(b);v=giro@u
        if np.dot(v,normal(c))<.949:continue
        q=a[:,None]+u[:,None]*mov[0]+v[:,None]*mov[1]
        d1=margen(*q)
        q=q[:,(d1>2.68)&(d1<4.6)]
        if q.size==0:continue
        inds=tuple(np.rint((q[::-1]+R)*2).astype(int))
        q=q[:,prohibido[inds]==0]
        if q.size==0:continue
        mejor=None
        for ancho in (13.8,12.,10.2,8.8):
            # Evitar que una esquina muy oblicua se proyecte sobre los carriles.
            f=q+u[:,None]*ancho;h=q+v[:,None]*ancho
            df=margen(*f);dh=margen(*h)
            candidatos=np.where((df>=2.8)&(dh>=2.8)&(df<4.92)&(dh<4.92))[0]
            for k in candidatos[np.argsort(abs(df[candidatos]-3.5)+abs(dh[candidatos]-3.5))[:14]]:
                origen=q[:,k]
                if not encaja(origen,u,v,ancho,ancho,.15):continue
                if not frente_limpio(origen,u,v,ancho,ancho) or not frente_limpio(origen,v,u,ancho,ancho):continue
                mejor=(origen,u,v,ancho);break
            if mejor:break
        if mejor:
            a,u,v,w=mejor
            if any(np.linalg.norm(e[0]-a)<(135 if distancia(*a)<350 else 209) for e in esquinas):continue
            reservar(puntos_lote(a,u,v,w,w))
            esquinas.append(mejor)
esquinas.sort(key=lambda e:np.linalg.norm(e[0]-centro))
print('Cuadras',len(bloques),'esquinas',len(esquinas),[(np.round(a,1).tolist(),an) for a,u,v,an in esquinas[:6]],flush=True)

# Lotes entre medianeras. Avanzar por el frente real de la manzana y
# buscar la línea de edificación donde falta la hilera completa.
prohibido |= ocupado
rng=random.Random(4077)
nuevos=[]
for num,p in bloques:
    for a,b in zip(p,np.roll(p,-1,axis=0)):
        largo=np.linalg.norm(b-a)
        if largo<15:continue
        u=normal(b-a);v=giro@u
        for s in np.arange(3.5,largo-4,4.):
            ancho=rng.uniform(7.6,11.6)
            if s+ancho>largo-1:continue
            # Buscar la distancia de llegada al cordón incluso si la alineación
            # catastral no es perfectamente paralela al pavimento moderno.
            centro_frente=a+u*(s+ancho*.5)
            q=centro_frente[:,None]+v[:,None]*np.arange(-6,8.5,.5)
            ds=margen(*q)
            ok=(ds>3.05)&(ds<4.35)&(prohibido[tuple(np.rint((q[::-1]+R)*2).astype(int))]==0)
            if not ok.any():continue
            orig=q[:,np.argmin(np.where(ok,abs(ds-3.62),99.))]-u*ancho*.5
            if not frente_limpio(orig,u,v,ancho,7):continue
            for fondo in (11.2,8.5,6.8,5.0):
                if not encaja(orig,u,v,ancho,fondo,.08):continue
                poli=puntos_lote(orig,u,v,ancho,fondo)
                if min(margen(*np.array(poli).T))<2.60:continue
                reservar(poli)
                nuevos.append((poli,round(rng.choice([3,4,5,6,7,8])*3.31+.72,2)))
                break
print('Lotes entre medianeras',len(nuevos),flush=True)

# Separar los volúmenes que invaden calles o esquinas. GEOS sólo se usa
# en el conversor, nunca se instala en la computadora del jugador.
import ctypes as ct
import ctypes.util
G=ct.CDLL(ctypes.util.find_library('geos_c') or 'libgeos_c.so.1')
P,I,F,S=ct.c_void_p,ct.c_int,ct.c_double,ct.c_char_p
def fn(nombre,ret,*a):
    f=getattr(G,'GEOS'+nombre)
    f.restype=ret;f.argtypes=a;return f
G.initGEOS(None,None)
wkt=fn('GeomFromWKT',P,S)
resta=fn('Difference',P,P,P)
destruir=fn('Geom_destroy',None,P)
clase=fn('GeomTypeId',I,P)
ngeom=fn('GetNumGeometries',I,P)
item=fn('GetGeometryN',P,P,I)
aro=fn('GetExteriorRing',P,P)
seq=fn('Geom_getCoordSeq',P,P)
cantidad=fn('CoordSeq_getSize',I,P,P)
xy=fn('CoordSeq_getXY',I,P,I,P,P)
buffer=fn('Buffer',P,P,F,I)
def geometria(p):
    return wkt(('POLYGON(('+','.join('%.4f %.4f'%tuple(q) for q in list(p)+[p[0]])+'))').encode())
def leer_pol(g):
    t=clase(g)
    if t in (6,7):
        for i in range(ngeom(g)):yield from leer_pol(item(g,i))
    if t!=3:return
    s=seq(aro(g))
    n=I();x=F();z=F()
    cantidad(s,ct.byref(n))
    p=[]
    for i in range(n.value-1):
        xy(s,i,ct.byref(x),ct.byref(z))
        pt=(round(x.value,2),round(z.value,2))
        if not p or pt!=p[-1]:p.append(pt)
    if p and p[-1]==p[0]:p.pop()
    if len(p)>=3:yield p
def recortar(p,cortes):
    g=geometria(p)
    for h in cortes:
        corte=resta(g,h)
        if not corte:
            sano=buffer(g,0.,2)
            corte=resta(sano,h)
            destruir(sano)
        destruir(g)
        if not corte:return []
        g=corte
    ret=list(leer_pol(g))
    destruir(g)
    return ret
def zonas(x,z,u,v):
    for i in range(floor(x/32),floor(u/32)+1):
        for j in range(floor(z/32),floor(v/32)+1):yield i,j
via=defaultdict(list)
radios=leer('anchos')
for i,s in enumerate(ba['roads']):
    if s[1]==3:continue
    r=radios.get(str(i),s[2])+1.78
    p=poligono(s[6])
    for (x,z),(u,v) in zip(p,p[1:]):
        if hypot(x-u,z-v)<.05:continue
        if distancia((x+u)*.5,(z+v)*.5)>1570+hypot(x-u,z-v)*.5:continue
        linea=wkt(('LINESTRING(%.3f %.3f,%.3f %.3f)'%(x,z,u,v)).encode())
        obj=buffer(linea,r,5)
        destruir(linea)
        for k in zonas(min(x,u)-r,min(z,v)-r,max(x,u)+r,max(z,v)+r):via[k].append(obj)
cortes=defaultdict(list)
fachadas=defaultdict(list)
huellas=[]
for m,(a,u,v,w) in enumerate(esquinas):
    ch=.2*w
    p=[a+v*ch,a+u*ch,a+u*w,a+(u+v)*w,a+v*w]
    huellas.append(p)
    x,z=np.min(p,axis=0);b,c=np.max(p,axis=0)
    # En el filo de los dos frentes se retira la tira de la pared vieja completa.
    caja=geometria([a-2.5*v-2.5*u,a+u*w-2.5*v,a+(u+v)*w,a+v*w-2.5*u])
    for k in zonas(x-4,z-4,b+4,c+4):cortes[k].append((x-4,z-4,b+4,c+4,caja))
    i,j=celda(*a)
    fachadas[i,j].append((a[0]-64*i,a[1]-64*j,atan2(-u[1],u[0]),w/12,rng.uniform(.89,1.07),m%4))
# Rehacer las caras de contorno. Para cada medianera compartida se conserva
# la altura mayor, y únicamente se omiten caras interiores en la colisión.
v=np.fromfile(DIST/'mapa/volumenes.bin',dtype='<u2').tolist()
pols=[]
i=0
while i<len(v):
    id=i;n,h=v[i:i+2];i+=2+n*2
    if not h or n<3 or id in baldios or (v[id+2]-24635)**2+(v[id+3]-18627)**2>15850**2:continue
    p=[((x-24510)/10.,(z-18670)/10.) for x,z in zip(v[id+2:i:2],v[id+3:i:2])]
    pols.append((id,p,max(3.25,h*.1)))
puntos=np.array([q for _,p,_ in pols for q in p])
offset=np.cumsum([0]+[len(p) for _,p,_ in pols[:-1]])
# Una arista larga puede cruzar una calle aunque ambos extremos estén a salvo.
siguiente=np.roll(puntos,-1,axis=0)
siguiente[np.roll(offset,-1)-1]=puntos[offset]
cerca=np.minimum.reduceat(margen(*puntos.T),offset)
for t in np.arange(1,10)*.1:
    cerca=np.minimum(cerca,np.minimum.reduceat(margen(*((1-t)*puntos+t*siguiente).T),offset))
limites=np.column_stack([np.minimum.reduceat(puntos,offset,axis=0),np.maximum.reduceat(puntos,offset,axis=0)])
poli=[]
correcciones=0
for (id,p,h),r,(x,z,b,c) in zip(pols,cerca,limites):
    cajas={}
    for k in zonas(x,z,b,c):
        for x0,z0,x1,z1,obj in cortes.get(k,()):
            if x1>x and x0<b and z1>z and z0<c:cajas[obj]=True
    if r<2.04 or max(b-x,c-z)>34.0:
        for k in zonas(x,z,b,c):cajas.update(dict.fromkeys(via.get(k,())))
    if cajas:
        ret=recortar(p,cajas)
        correcciones+=1
        for q in ret:
            if abs(sum(a*d-c*b for (a,b),(c,d) in zip(q,q[1:]+q[:1])))>.04:poli.append((id,q,h))
    else:poli.append((id,p,h))
for j,(p,h) in enumerate(nuevos):
    poli.append((-10-j,[(round(q[0],2),round(q[1],2)) for q in p],h))
print('Plantas procesadas',len(poli),'revisadas contra límites',correcciones,flush=True)


# El mapa para navegación y colisiones se redibuja con los mismos polígonos.
# En el anillo de carga que queda fuera de los 1.500 m preservar el catastro.
suelo=Image.new('L',(N*2,N*2));gd=ImageDraw.Draw(suelo)
for _,p,_ in poli:pintar(gd,p,1)
for s in solares:pintar(gd,poligono(s['v']),1)
for p in huellas:pintar(gd,p,1)
for obj in obras:
    o=np.array([obj['x'],obj['z']])-O
    u=np.array([obj['dx'],obj['dz']]);v=giro@u;r=obj['ancho']-.22
    pintar(gd,puntos_lote(o-u*11.94-v*r,u,v,23.88,r*2),1)
mascara=np.array(suelo)
del gd,suelo
xmask=(np.arange(2*N)*.5-R-12.5)**2
for z in range(2*N):
    m=xmask+(z*.5-R+4.3)**2<=1500**2
    ocupado[z,m]=mascara[z,m]
del mascara
# Reutilizar las posiciones centimétricas exactas del tipo 22, también entre sectores.
comercios=defaultdict(list)
for (i,j),(paredes,_) in secciones.items():
    for x,z,u,w,h,y,t,_ in paredes:
        if t!=22:continue
        a,b=64*i+(x+u)*.005,64*j+(z+w)*.005
        lon=hypot(u-x,w-z)
        obj=(a,b,(u-x)/lon,(w-z)/lon,lon*.005)
        for key in zonas(a-3.5,b-3.5,a+3.5,b+3.5):comercios[key].append(obj)
vanos=set()
def recortes(x,z,u,w):
    # Intersección segmento / caja orientada. Un mismo local puede cruzar
    # varias paredes, incluso cuando el centro cae en el sector contiguo.
    rangos=[]
    for key in zonas(min(x,u),min(z,w),max(x,u),max(z,w)):
        for a,b,tx,tz,mitad in comercios.get(key,()):
            if a+3.4<min(x,u) or a-3.4>max(x,u) or b+3.4<min(z,w) or b-3.4>max(z,w):continue
            ini,fin=0.,1.
            for ex,ez,lo,hi in ((tx,tz,-mitad-.012,mitad+.012),(-tz,tx,-1.567,.46)):
                p=(x-a)*ex+(z-b)*ez
                delta=(u-x)*ex+(w-z)*ez
                if abs(delta)<1e-7:
                    if p<lo or p>hi:ini=1.;fin=0.;break
                else:
                    r,s=(lo-p)/delta,(hi-p)/delta
                    ini=max(ini,min(r,s));fin=min(fin,max(r,s))
                if ini>=fin:break
            if fin>ini:
                vanos.add((a,b))
                rangos.append((ini,fin))
    return sorted(set(rangos))

def trozo(x,z,u,w,h,t,solido,bajo=0):
    largo=hypot(u-x,w-z)
    if largo<.013:return
    a,b=(x+u)*.5,(z+w)*.5
    if largo>44.:
        trozo(x,z,a,b,h,t,solido,bajo)
        trozo(a,b,u,w,h,t,solido,bajo)
        return
    rec=tramo_interior(x,z,u,w)
    if not rec:return
    if rec!=(0.,1.):
        p,q=rec
        x,z,u,w=x+p*(u-x),z+p*(w-z),x+q*(u-x),z+q*(w-z)
        a,b=(x+u)*.5,(z+w)*.5
        largo=hypot(u-x,w-z)
        if largo<.013:return
    i,j=celda(a,b)
    tono=round(175+65*abs(.83*(w-z)-.56*(u-x))/largo)
    secciones[i,j][0 if solido else 1].append((round((x-64*i)*100),round((z-64*j)*100),
        round((u-64*i)*100),round((w-64*j)*100),round(min(h,255)*100),round(bajo*100),t,tono))

def triangulos(p):
    # Corte de orejas para cubiertas cóncavas, sin formar abanicos sobre la calle.
    def cruz(a,b,c):return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    q=p.copy()
    if sum(a*d-c*b for (a,b),(c,d) in zip(q,q[1:]+q[:1]))<0:q.reverse()
    while len(q)>3:
        for j,b in enumerate(q):
            a,c=q[j-1],q[(j+1)%len(q)]
            s=cruz(a,b,c)
            if abs(s)<1e-6:break
            if s<0:continue
            if any(k!=a and k!=b and k!=c and cruz(a,b,k)>=0 and cruz(b,c,k)>=0 and cruz(c,a,k)>=0 for k in q):continue
            yield a,b,c
            break
        else:
            # Una autointersección del dato catastral puede separar dos anillos.
            g=geometria(q);limpio=buffer(g,0.,2);destruir(g)
            for pieza in leer_pol(limpio):
                if len(pieza)<len(q):yield from triangulos(pieza)
            destruir(limpio)
            return
        q.pop(j)
    if len(q)==3:yield q

cubiertas=defaultdict(list)
aristas={}
for id,p,h in poli:
    for a,b in zip(p,p[1:]+p[:1]):
        if a==b:continue
        clave=(a,b) if a<b else (b,a)
        if clave not in aristas or aristas[clave][0]<h:aristas[clave]=(h,id,a,b)
    if distancia(*p[0])>1510:continue
    for tri in triangulos(p):
        x=(tri[0][0]+tri[1][0]+tri[2][0])/3;z=(tri[0][1]+tri[1][1]+tri[2][1])/3
        if distancia(x,z)>1500:continue
        i,j=celda(x,z)
        cubiertas[i,j].extend((a-64*i,h,b-64*j) for a,b in tri)
print('Aristas',len(aristas),'cubiertas',sum(len(v)//3 for v in cubiertas.values()),flush=True)
for p in huellas:
    for (x,z),(u,w) in zip(p,p[1:]+p[:1]):
        trozo(x,z,u,w,5.,42,True)
def casa(x,z):return ocupado[round(2*(z+R)),round(2*(x+R))]
def paño(x,z,u,w,h,t,activo):
    avance=0.
    for a,b in recortes(x,z,u,w):
        if b<=avance:continue
        if a>avance:trozo(x+(u-x)*avance,z+(w-z)*avance,x+(u-x)*a,z+(w-z)*a,h,t,activo)
        inicio=max(avance,a)
        trozo(x+(u-x)*inicio,z+(w-z)*inicio,x+(u-x)*b,z+(w-z)*b,h,t,activo,3.22)
        avance=b
    if avance<1.:trozo(x+(u-x)*avance,z+(w-z)*avance,u,w,h,t,activo)

for h,id,(x,z),(u,w) in aristas.values():
    cx,cz=(x+u)*.5,(z+w)*.5
    l=hypot(u-x,w-z)
    if l<.012:continue
    nx,nz=(w-z)/l,(x-u)/l
    libre=not casa(cx+nx*.92,cz+nz*.92) or not casa(cx-nx*.92,cz-nz*.92)
    if not libre:
        for a,b in ((x,z),(u,w)):
            if not casa(a+nx*.68,b+nz*.68) or not casa(a-nx*.68,b-nz*.68):
                libre=True;break
    tipo=1+((id*15731>>4)%12)
    if not libre or l<1.76:tipo=13
    paño(x,z,u,w,h,tipo,libre or l>=10)
print('Vanos',len(vanos),'de',len(tiendas),flush=True)
destino=C/'barrio.nuevo'
with destino.open('wb') as f:
    def pack(fmt,*args):f.write(struct.pack('<'+fmt,*args))
    pack('I',len(tiendas))
    for q in tiendas:pack('ff',*q)
    bits=np.packbits(ocupado,bitorder='little').tobytes()
    b=zlib.compress(bits,7)
    pack('II',len(bits),len(b));f.write(b)
    pack('I',len(secciones))
    for (i,j),(sol,extras) in sorted(secciones.items()):
        datos=zlib.compress(b''.join(record.pack(*f) for f in sol+extras),6)
        f.write(cab.pack(i,j,len(sol),len(sol)+len(extras),len(datos)))
        f.write(datos)
with (C/'cubiertas.bin').open('wb') as f:
    for i,j in sorted(set(cubiertas)|set(fachadas)):
        a=cubiertas[i,j]
        datos=zlib.compress(np.asarray(a,dtype='<f4').tobytes(),5) if a else b''
        f.write(struct.pack('<hhIIH',i,j,len(a),len(datos),len(fachadas[i,j])))
        f.write(datos)
        for q in fachadas[i,j]:f.write(struct.pack('<fffffB',*q))
destino.replace(C/'barrio.bin')
print('Edificios de esquina por estilo',Counter(n%4 for n in range(len(esquinas))))
for m,(a,u,v,w) in enumerate(esquinas[:8]):
    pos=a-(u+v)*9.2
    print('Vista',m%4,*np.round(pos,4),round(atan2(u[0]+v[0],u[1]+v[1])+math.pi,4))

