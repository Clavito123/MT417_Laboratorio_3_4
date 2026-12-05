from pathlib import Path
import ctypes as C, subprocess, tempfile, sys, json
import numpy as np
from P10c_referencia import run, encode_block, decode_block,N,B
root=Path(__file__).resolve().parent
wav=Path(sys.argv[1]) if len(sys.argv)>1 else root.parent/'originales/P10A00.WAV'
out=root/'resultados'; x,y,fs,payload,metrics=run(wav,out)
with tempfile.TemporaryDirectory() as tmp:
    so=Path(tmp)/'ima.so'; src=root/'Arduino/P10c_ADPCM/ima_adpcm.c'
    subprocess.run(['gcc','-std=c99','-Wall','-Wextra','-Werror','-O2','-shared','-fPIC',str(src),'-o',str(so)],check=True)
    lib=C.CDLL(str(so)); S=C.POINTER(C.c_int16); U=C.POINTER(C.c_uint8)
    lib.ima_encode.argtypes=[S,U,C.POINTER(C.c_int)];lib.ima_decode.argtypes=[U,S]
    lib.ima_encode.restype=lib.ima_decode.restype=C.c_int
    a=(C.c_int16*N)(); b=(C.c_uint8*B)(); d=(C.c_int16*N)(); idx=C.c_int(0)
    for start in range(0,len(x),N):
        v=x[start:start+N];v=np.pad(v,(0,N-len(v)),mode='edge');a[:]=v.tolist()
        assert lib.ima_encode(a,b,C.byref(idx))==0
        off=start//N*B;assert bytes(b)==payload[off:off+B]
        assert lib.ima_decode(b,d)==0
        assert np.array_equal(np.array(d)[:min(N,len(x)-start)],y[start:start+N])
    rng=np.random.default_rng(417)
    for v in [np.zeros(N,dtype=int),np.full(N,-32768),np.full(N,32767),np.resize([-32768,32767],N),rng.integers(-32768,32768,N)]:
        for j in [0,1,88]:
            idx=C.c_int(j);a[:]=v.tolist();ref,end=encode_block(v,j)
            assert lib.ima_encode(a,b,C.byref(idx))==0 and bytes(b)==ref and idx.value==end
            assert lib.ima_decode(b,d)==0 and list(d)==decode_block(ref)
    b[2]=89;assert lib.ima_decode(b,d)==-1
    b[2]=0;b[3]=1;assert lib.ima_decode(b,d)==-1
result={'blocks_c_python_identical':metrics['blocks'],'decoded_samples_identical':len(x),'edge_cases':15,'invalid_headers_rejected':2,'gcc':'C99 -Wall -Wextra -Werror -O2'}
(out/'P10c_verificacion.json').write_text(json.dumps(result,indent=2));print(result)
