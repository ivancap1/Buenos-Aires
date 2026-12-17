"""Mapa periódico del revoque, grano y chorreado para los materiales de Godot."""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter

N=1024
rng=np.random.default_rng(201957)
def ruido(y,x):
    f=gaussian_filter(rng.normal(size=(N,N)).astype('f'),(y,x),mode='wrap')
    return f/f.std()
grano=ruido(.35,.35)
polvo=ruido(1.2,1.2)
cal=ruido(4.,4.)
nube=ruido(22.,23.)
velos=ruido(48.,64.)
sal=velos*.55+nube*.49+cal*.29+polvo*.19+grano*.13
agua=ruido(89.,4.)*.54+ruido(30.,1.2)*.31+ruido(113.,22.)*.54+polvo*.11
datos=np.stack([sal,agua,cal*.45+grano*.77+polvo*.4],axis=2)
salida=Path(__file__).resolve().parents[1]/'GodotBollini/datos/ciudad/revoque.bin'
salida.write_bytes(np.uint8(np.clip(127.5+57.*datos,0,255)).tobytes())
