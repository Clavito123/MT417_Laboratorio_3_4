import wave,struct, pathlib, argparse
import numpy as np

def prepare(wav,adpcm,output):
    with wave.open(str(wav),'rb') as f: x=np.frombuffer(f.readframes(f.getnframes()),'<i2')
    raw=pathlib.Path(adpcm).read_bytes(); off=12
    while raw[off:off+4]!=b'data':
        n=struct.unpack_from('<I',raw,off+4)[0];off+=8+n+(n%2)
    data=raw[off+8:]; total=len(x)//505
    # Deterministic spread across the recording, only full blocks.
    ids=np.linspace(0,total-1,32,dtype=int)
    def fnv(b):
        h=2166136261
        for v in b:h=((h^v)*16777619)&0xffffffff
        return h
    lines=['#pragma once','#include <stdint.h>','// 32 complete blocks sampled uniformly from P10A00.WAV.','static constexpr int NB=32;','static const int16_t pcm[NB][505] = {']
    for i in ids:lines.append('{'+','.join(map(str,x[i*505:(i+1)*505]))+'},')
    lines+=['};','static const uint8_t initialIndex[NB]={'+','.join(str(data[i*256+2]) for i in ids)+'};','static const uint32_t expectedHash[NB]={'+','.join(hex(fnv(data[i*256:(i+1)*256]))+'u' for i in ids)+'};','static const uint32_t blockId[NB]={'+','.join(map(str,ids))+'};']
    pathlib.Path(output).write_text('\n'.join(lines)+'\n')
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('wav');p.add_argument('adpcm');p.add_argument('output');a=p.parse_args();prepare(a.wav,a.adpcm,a.output)
