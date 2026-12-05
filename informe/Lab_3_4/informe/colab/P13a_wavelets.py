from pathlib import Path
import numpy as np
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection
import csv
# Ejecutar en la carpeta raíz del proyecto, o en Colab.
OUT = Path('informe/figuras'); OUT.mkdir(parents=True, exist_ok=True)
DATA = Path('datos/parte3/P13_wavelets/13a'); DATA.mkdir(parents=True, exist_ok=True)
r = np.sqrt(3)
filters = {'Haar':np.ones(2)/np.sqrt(2), 'db2':np.array([1-r,3-r,3+r,1+r])/(4*np.sqrt(2))}
def bank(h):
    g = (-1.)**(np.arange(len(h))+1)*h[::-1]
    return h,g,h[::-1],g[::-1]
def save(fig,name):
    for ext in ('pdf','png'):
        fig.savefig(OUT / f'{name}.{ext}',dpi=220,bbox_inches='tight')
    plt.show(); plt.close(fig)
# Respuestas de análisis y verificación algebraica por convolución.
w = np.linspace(0,np.pi,2049)
fig,axs=plt.subplots(1,2,figsize=(8.4,3.1),sharey=True,layout='constrained')
rows=[]
for ax,(name,h) in zip(axs,filters.items()):
    h,g,f,q=bank(h); n=np.arange(len(h)); E=np.exp(-1j*w[:,None]*n)
    for filt,label,sty in [(h,'Pasa bajas $H_0$','-'),(g,'Pasa altas $H_1$','--')]:
        ax.plot(w/np.pi,20*np.log10(np.maximum(np.abs(E@filt),1e-5)),sty,label=label)
    ax.set(title=name,xlabel=r'Frecuencia normalizada $\omega/\pi$',ylim=(-80,7)); ax.grid(alpha=.25); ax.legend(fontsize=8)
    v=np.convolve(h,f)+np.convolve(g,q); target=np.zeros_like(v); target[len(h)-1]=2
    alias=np.convolve(h*(-1.)**n,f)+np.convolve(g*(-1.)**n,q)
    rows.append([name,len(h)-1,np.max(np.abs(v-target)),np.max(np.abs(alias))]); print(rows[-1])
axs[0].set_ylabel('Magnitud (dB)'); fig.suptitle('P13(a). Filtros de análisis ortonormales'); save(fig,'P13a_filtros')
with (DATA/'P13a_verificacion_PR.csv').open('w',newline='') as f:
    wr=csv.writer(f); wr.writerow(['wavelet','retardo_muestras','error_distorsion_max','error_alias_max']); wr.writerows(rows)
# Teselación nominal común a 44.1 kHz: no es soporte exacto de ventanas.
fs=44100; end=576; fig,axs=plt.subplots(2,2,figsize=(9,6.2),layout='constrained')
def draw(ax,bands,title,top):
    lines=[]
    for low,high,hop in bands:
        if low>=top: continue
        high=min(high,top)
        lines += [[(0,low),(end/fs*1000,low)],[(0,high),(end/fs*1000,high)]]
        for n in range(0,end+1,hop):
            t=n/fs*1000; lines.append([(t,low),(t,high)])
    ax.add_collection(LineCollection(lines,colors='C0',linewidths=.55,alpha=.8)); ax.set(xlim=(0,end/fs*1000),ylim=(0,top),title=title,xlabel='Tiempo (ms)',ylabel='Frecuencia (Hz)')
ny=fs/2; dwt=[(fs/2**(j+1),fs/2**j,2**j) for j in range(1,6)]+[(0,fs/64,32)]
draw(axs[0,0],dwt,'DWT, 5 niveles (octavas)',ny)
draw(axs[0,1],[(i*ny/32,(i+1)*ny/32,32) for i in range(32)],'Banco polifásico, 32 bandas',ny)
for ax,k,hop,lab in [(axs[1,0],576,576,'MDCT larga'),(axs[1,1],192,192,'MDCT corta')]:
    draw(ax,[(i*ny/k,(i+1)*ny/k,hop) for i in range(k)],lab+' (primeras 2 subbandas)',ny/16)
fig.suptitle('P13(a). Teselación nominal a 44,1 kHz; MDCT con zoom en frecuencia'); save(fig,'P13a_teselacion')
