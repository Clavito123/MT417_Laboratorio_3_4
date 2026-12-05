from pathlib import Path
import struct, wave, math, csv
import numpy as np
STEP = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
ADJ = (-1,-1,-1,-1,2,4,6,8)
N, B = 505, 256

def advance(code, pred, i):
    s=STEP[i]
    mag=(s//8)+(s if code&4 else 0)+(s//2 if code&2 else 0)+(s//4 if code&1 else 0)
    pred=max(-32768,min(32767,pred + (-mag if code&8 else mag)))
    return pred,max(0,min(88,i+ADJ[code&7]))

def encode_block(x,i=0):
    assert len(x)==N and 0<=i<=88
    pred=int(x[0]); out=bytearray(struct.pack('<hBB',pred,i,0))
    low=0
    for n,sample in enumerate(x[1:]):
        diff=int(sample)-pred; code=8 if diff<0 else 0; rem=abs(diff); step=STEP[i]
        for bit,weight in ((4,step),(2,step//2),(1,step//4)):
            if rem>=weight: code|=bit; rem-=weight
        pred,i=advance(code,pred,i)
        if n%2==0: low=code
        else: out.append(low|(code<<4))
    return bytes(out),i

def decode_block(b):
    assert len(b)==B
    pred,i,res=struct.unpack('<hBB',b[:4]); assert 0<=i<=88 and res==0
    out=[pred]
    for byte in b[4:]:
        for code in (byte&15,byte>>4):
            pred,i=advance(code,pred,i); out.append(pred)
    return out

def run(wav_path,outdir):
    outdir=Path(outdir);outdir.mkdir(parents=True,exist_ok=True)
    with wave.open(str(wav_path),'rb') as w:
        assert w.getnchannels()==1 and w.getsampwidth()==2 and w.getcomptype()=='NONE'
        fs=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').copy()
    if len(x)==0: raise ValueError('Audio vacio')
    payload=bytearray(); y=[]; idx=0
    for start in range(0,len(x),N):
        v=x[start:start+N]; v=np.pad(v,(0,N-len(v)),mode='edge')
        block,idx=encode_block(v,idx); payload.extend(block); y.extend(decode_block(block))
    y=np.array(y[:len(x)],dtype='<i2'); size=len(payload)
    fmt=struct.pack('<HHIIHHHH',0x11,1,fs,fs*B//N,B,4,2,N)
    riff=b'WAVE'+b'fmt '+struct.pack('<I',len(fmt))+fmt+b'fact'+struct.pack('<II',4,len(x))+b'data'+struct.pack('<I',size)+payload
    (outdir/'P10c_ADPCM.wav').write_bytes(b'RIFF'+struct.pack('<I',len(riff))+riff)
    with wave.open(str(outdir/'P10c_reconstruido.wav'),'wb') as w:
        w.setparams((1,2,fs,0,'NONE','not compressed'));w.writeframes(y.tobytes())
    a=x.astype(float); e=a-y.astype(float); snr=10*np.log10(np.dot(a,a)/np.dot(e,e)) if np.dot(e,e)>0 else float('inf')
    metrics={'fs':fs,'samples':len(x),'blocks':size//B,'padding_samples':size//B*N-len(x),'pcm_bytes':len(x)*2,'adpcm_bytes':size,'wav_adpcm_bytes':len(riff)+8,'wav_original_bytes':Path(wav_path).stat().st_size,'snr_db':float(snr)}
    with (outdir/'P10c_metricas.csv').open('w',newline='') as f:
        wr=csv.writer(f);wr.writerow(metrics.keys());wr.writerow(metrics.values())
    print(metrics)
    return x,y,fs,bytes(payload),metrics

if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser();p.add_argument('wav');p.add_argument('output');a=p.parse_args();run(a.wav,a.output)
