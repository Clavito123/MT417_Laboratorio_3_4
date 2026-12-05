def plot_comparison(x,y,fs,outdir):
    import matplotlib.pyplot as plt
    import numpy as np
    from pathlib import Path
    # Deterministic: select the 40-ms segment with greatest RMS among nonoverlapping windows.
    length=int(round(.04*fs)); count=len(x)//length
    if count:
        energy=np.mean(x[:count*length].astype(float).reshape(count,length)**2,axis=1)
        start=int(np.argmax(energy))*length
    else: start=0
    end=min(len(x),start+length); t=np.arange(end-start)*1000/fs
    a=x[start:end].astype(float)/32768; b=y[start:end].astype(float)/32768
    fig,ax=plt.subplots(2,1,figsize=(7.2,4.0),sharex=True,layout='constrained')
    ax[0].plot(t,a,label='PCM original',lw=1.1);ax[0].plot(t,b,label='Reconstrucción IMA ADPCM',lw=.85,alpha=.8)
    ax[0].set_title(f'Fragmento de 40 ms de mayor RMS (inicio: {start/fs:.3f} s)');ax[0].set_ylabel('Amplitud normalizada');ax[0].legend(loc='best',fontsize=8);ax[0].grid(alpha=.25)
    ax[1].plot(t,a-b,label='Error PCM − ADPCM',lw=.9);ax[1].set_xlabel('Tiempo relativo (ms)');ax[1].set_ylabel('Error normalizado');ax[1].legend(fontsize=8);ax[1].grid(alpha=.25)
    for ext in ('pdf','png'): fig.savefig(Path(outdir)/('P10c_reconstruccion.'+ext),dpi=200)
    plt.close(fig)
