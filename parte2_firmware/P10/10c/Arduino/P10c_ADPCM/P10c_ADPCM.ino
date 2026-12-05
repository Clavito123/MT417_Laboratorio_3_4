#include <Arduino.h>
#include "ima_adpcm.h"
static int16_t x[IMA_SAMPLES], y[IMA_SAMPLES];
static uint8_t b[IMA_BYTES];
void setup(){
  Serial.begin(115200); delay(1000);
  Serial.println("P10c: prueba digital sin microfono ni SD");
  for(int k=0;k<IMA_SAMPLES;k++) x[k]=(int16_t)(12000.0*sin(2.0*PI*440.0*k/44100.0));
  int idx=0;
  if(ima_encode(x,b,&idx)||ima_decode(b,y)){Serial.println("ERROR");return;}
  double sx=0,se=0; for(int k=0;k<IMA_SAMPLES;k++){double d=(double)x[k]-y[k];sx+=(double)x[k]*x[k];se+=d*d;}
  Serial.printf("samples=%d bytes=%d index_final=%d first_ok=%d SNR_dB=%.4f\n",IMA_SAMPLES,IMA_BYTES,idx,x[0]==y[0],10*log10(sx/se));
  Serial.print("header_hex=");for(int k=0;k<4;k++)Serial.printf("%02X ",b[k]);Serial.println();
  Serial.println("FIN P10c (no es medicion de ciclos)");
}
void loop(){delay(1000);}
