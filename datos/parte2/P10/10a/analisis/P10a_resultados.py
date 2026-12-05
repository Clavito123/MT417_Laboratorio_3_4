from pathlib import Path
import wave, math, struct, json
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

def analizar(carpeta, salida):
    carpeta, salida = Path(carpeta), Path(salida)
    salida.mkdir(parents=True, exist_ok=True)
    t = pd.read_csv(carpeta/'P10A00.CSV')
    m = dict(s.split('=',1) for s in (carpeta/'P10A00.TXT').read_text().splitlines() if '=' in s)
    p=carpeta/'P10A00.WAV'
    fs=int(m['fs']); B=int(m['block_bytes']); R=2*fs; n=int(m['captured_samples']); K=len(t)
    assert m['valid']==m['csv_ok']=='1' and all(m[k]=='0' for k in ('read_errors','dma_overflows','pool_full'))
    assert K==int(m['blocks'])==math.ceil(n*2/B) and np.array_equal(t.block,np.arange(1,K+1))
    assert n==60*fs and t.pcm_bytes.sum()==n*2==int(m['written_pcm_bytes'])
    assert (t.total_us==t.write_us+t.flush_us).all() and (np.diff(t.t_us)>=t.total_us.to_numpy()[:-1]).all()
    with wave.open(str(p),'rb') as w:
        assert (w.getnchannels(),w.getsampwidth(),w.getframerate(),w.getnframes())==(1,2,fs,n)
        x=np.frombuffer(w.readframes(n),dtype='<i2').astype(float)/32768
    with p.open('rb') as f:
        h=f.read(12); assert h[:4]==b'RIFF' and h[8:]==b'WAVE' and struct.unpack('<I',h[4:8])[0]+8==p.stat().st_size
        chunks=[]
        while (b:=f.read(8)):
            tag,size=struct.unpack('<4sI',b); chunks.append((tag,size,f.tell())); f.seek(size+size%2,1)
        assert f.tell()==p.stat().st_size and (b'data',n*2,512) in chunks
    L=t.total_us.to_numpy()/1000; tb=B/R*1000; lm=L.max(); mean=L.mean(); q=int(m['max_pool_used']); P=int(m['pool_blocks'])
    assert lm==int(m['max_total_us'])/1000 and abs(mean-float(m['mean_total_us'])/1000)<1e-6
    assert t.pool_used.max()<=q<=P
    pctl=lambda a: float(np.sort(L)[math.ceil(a*K)-1])
    rec=max(math.ceil(1.5*R*lm/1000/B)+2,q+1)
    out=dict(samples=n,fs_Hz=fs,duration_s=n/fs,file_bytes=p.stat().st_size,blocks=K,min_ms=L.min(),mean_ms=mean,median_ms=np.median(L),std_sample_ms=L.std(ddof=1),p95_ms=pctl(.95),p99_ms=pctl(.99),max_ms=lm,block_period_ms=tb,blocks_above_period=int((L>tb).sum()),service_bytes_s=K*B/(L.sum()/1000),min_stall_bytes=math.ceil(R*lm/1000),peak_pool_used=q,peak_at_write=int(t.pool_used.max()),pool_blocks=P,recommended_blocks=rec,recommended_bytes=rec*B,clips=int(m['clips']),capture_wall_s=int(m['capture_wall_us'])/1e6,header_close_ms=int(m['header_close_us'])/1000,rms_normalized=float(np.sqrt(np.mean(x*x))),peak_normalized=float(np.max(np.abs(x))),mean_normalized=float(np.mean(x)))
    pd.DataFrame([out]).to_csv(salida/'P10a_resumen.csv',index=False)
    plt.rcParams.update({'font.size':10,'axes.spines.top':False,'axes.spines.right':False,'pdf.fonttype':42})
    def save(fig,name):
        for ext in ('pdf','png'):fig.savefig(salida/(name+'.'+ext),dpi=200,bbox_inches='tight')
        plt.close(fig)
    fig,ax=plt.subplots(figsize=(8,3.15),layout='constrained')
    ax.plot(t.t_us/1e6,L,lw=.75,label='Escritura + sincronización')
    ax.axhline(tb,ls='--',label=f'Periodo del bloque: {tb:.2f} ms')
    i=int(np.argmax(L)); ax.scatter(t.t_us.iloc[i]/1e6,lm,s=25,zorder=4)
    ax.annotate(f'Máx.: {lm:.3f} ms', (t.t_us.iloc[i]/1e6,lm), xytext=(8,8),textcoords='offset points')
    ax.set(xlabel='Tiempo desde el inicio (s)',ylabel='Latencia (ms)',title='Latencia de escritura en microSD',xlim=(0,60.5),ylim=(0,82));ax.legend(loc='upper left',fontsize=8);ax.grid(alpha=.2)
    save(fig,'P10a_latencia')
    fig,ax=plt.subplots(figsize=(8,2.8),layout='constrained')
    ax.step(t.t_us/1e6,t.pool_used,where='post',lw=.8,label='Ocupación al iniciar cada escritura (CSV)')
    ax.axhline(q,ls=':',label=f'Máximo reportado por firmware: {q}')
    ax.axhline(P,ls='--',label=f'Capacidad del buffer: {P}')
    ax.set(xlabel='Tiempo desde el inicio (s)',ylabel='Bloques ocupados',title='Ocupación de la memoria circular',xlim=(0,60.5),ylim=(0,P+2),yticks=[0,1,2,3,5,8,12,16]);ax.legend(loc='center right',fontsize=8);ax.grid(alpha=.2)
    save(fig,'P10a_ocupacion')
    fig,ax=plt.subplots(figsize=(8,2.7),layout='constrained')
    # Envolvente min-max por bloques de 10 ms, sin perder los picos.
    step=fs//100; frames=x[:len(x)//step*step].reshape(-1,step); tt=(np.arange(len(frames))+.5)*step/fs
    ax.fill_between(tt,frames.min(axis=1),frames.max(axis=1),label='Mínimo–máximo (10 ms)')
    ax.set(xlabel='Tiempo (s)',ylabel='Amplitud normalizada (FS)',title='Grabación PCM adquirida por el INMP441',xlim=(0,60));ax.grid(alpha=.2);ax.legend(fontsize=8)
    save(fig,'P10a_audio')
    return out

if __name__=='__main__':
    import sys
    print(analizar(sys.argv[1] if len(sys.argv)>1 else '.',sys.argv[2] if len(sys.argv)>2 else 'procesados'))
