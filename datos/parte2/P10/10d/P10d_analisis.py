from pathlib import Path
import argparse, csv, wave, subprocess
import numpy as np
import matplotlib.pyplot as plt

def read(p):
    with wave.open(str(p),'rb') as w:
        assert w.getnchannels()==1 and w.getsampwidth()==2
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(np.float64)/32768,w.getframerate()

def evaluate(x,y,fs):
    assert len(x)==len(y)
    e=x-y
    snr=10*np.log10(np.sum(x*x)/np.sum(e*e))
    n=round(.020*fs); k=len(x)//n
    a=x[:k*n].reshape(k,n); b=e[:k*n].reshape(k,n)
    p=np.mean(a*a,axis=1); q=np.mean(b*b,axis=1)
    active=p>=1e-6 # -60 dBFS RMS relative to peak FS
    seg=10*np.log10(p[active]/np.maximum(q[active],1e-30))
    return float(snr),float(np.mean(np.clip(seg,-10,35))),int(active.sum()),k

def run(original, adpcm, rebuilt, out):
    out=Path(out);out.mkdir(exist_ok=True,parents=True)
    original,adpcm,rebuilt=map(Path,(original,adpcm,rebuilt))
    x,fs=read(original); a,fa=read(rebuilt); assert fs==fa and len(x)==len(a)
    mp3=out/'P10d_MP3_ref_192.mp3'; decoded=out/'P10d_MP3_ref_reconstruido.wav'
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(original),'-ac','1','-ar',str(fs),'-c:a','libmp3lame','-b:a','192k',str(mp3)],check=True)
    subprocess.run(['ffmpeg','-v','error','-y','-i',str(mp3),'-c:a','pcm_s16le',str(decoded)],check=True)
    m,fm=read(decoded);assert fm==fs and len(m)==len(x), 'Verificar compensacion de retardo MP3'
    dur=len(x)/fs; rows=[]
    for name,p,y in [('PCM',original,x),('IMA ADPCM',adpcm,a),('MP3 referencia LAME',mp3,m)]:
        size=p.stat().st_size; metrics=(float('inf'),float('inf'),None,None) if name=='PCM' else evaluate(x,y,fs)
        rows.append([name,size,8*size/dur/1000,original.stat().st_size/size,*metrics])
    with (out/'P10d_metricas.csv').open('w',newline='') as f:
        w=csv.writer(f);w.writerow(['formato','bytes','kbps_archivo','ratio','snr_db','snr_seg_db','ventanas_activas','ventanas_totales']);w.writerows(rows)
    fig,ax=plt.subplots(figsize=(6.8,3.2),layout='constrained'); xx=np.arange(2); width=.34
    ax.bar(xx-width/2,[r[4] for r in rows[1:]],width,label='SNR global');ax.bar(xx+width/2,[r[5] for r in rows[1:]],width,label='SNR segmentada');ax.set_xticks(xx,['IMA ADPCM','MP3 LAME (referencia)']);ax.set_ylabel('SNR (dB)');ax.set_title('P10(d): calidad objetiva a tasas comparables');ax.legend();ax.grid(axis='y',alpha=.25)
    for c in ax.containers: ax.bar_label(c,fmt='%.2f',padding=2)
    ax.set_ylim(0,max(r[i] for r in rows[1:] for i in (4,5))*1.25)
    for ext in ['pdf','png']:fig.savefig(out/f'P10d_SNR.{ext}',dpi=200)
    print(rows)
    return rows
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('original');p.add_argument('adpcm');p.add_argument('reconstruido');p.add_argument('salida');a=p.parse_args();run(a.original,a.adpcm,a.reconstruido,a.salida)
