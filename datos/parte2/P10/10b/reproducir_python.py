import wave, numpy as np, sys
with wave.open(sys.argv[1], 'rb') as w:
    fs=w.getframerate(); x=np.frombuffer(w.readframes(w.getnframes()),dtype='<i2').astype(float)
for name,a,b in [('Voz',10,30),('Musica',30,50),('Completa',0,60)]:
    z=x[a*fs:b*fs]; z-=z.mean(); r=np.dot(z[:-1],z[1:])/np.dot(z,z)
    print(name,r,-10*np.log10(1-r*r),-10*np.log10(2*(1-r)))
