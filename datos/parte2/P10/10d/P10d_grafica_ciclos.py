from pathlib import Path
import csv
import matplotlib.pyplot as plt

def graficar(archivo, destino):
    with open(archivo, newline='') as f:
        datos = list(csv.DictReader(f))
    nombres = ['ADPCM: codificar','ADPCM: decodificar','PCM: empaquetar','PCM: desempaquetar']
    media = [float(r['mean_cycles_per_sample']) for r in datos]
    minimo = [float(r['min_cycles_per_sample']) for r in datos]
    maximo = [float(r['max_cycles_per_sample']) for r in datos]
    fig, ax = plt.subplots(figsize=(7,3.4), layout='constrained')
    ax.barh(nombres, media, xerr=[[m-l for m,l in zip(media,minimo)],[h-m for h,m in zip(maximo,media)]], capsize=3)
    ax.invert_yaxis()
    ax.set_xlabel('Ciclos de CPU por muestra')
    ax.set_title('Costo computacional en ESP32 a 240 MHz')
    ax.set_xlim(0,135)
    ax.grid(axis='x', alpha=.25)
    for i,m in enumerate(media):
        ax.text(maximo[i]+2,i,f'{m:.2f}',va='center',fontsize=9)
    fig.text(.99,.01,'Barras de error: mínimo y máximo observados, una ejecución.',ha='right',fontsize=8)
    destino=Path(destino); destino.mkdir(parents=True,exist_ok=True)
    for ext in ['pdf','png']:
        fig.savefig(destino/f'P10d_ciclos.{ext}',dpi=180)
    plt.close(fig)

if __name__ == '__main__':
    base=Path(__file__).resolve().parent
    graficar(base/'originales/P10d_medicion_01_transcrita.csv',base/'resultados')
