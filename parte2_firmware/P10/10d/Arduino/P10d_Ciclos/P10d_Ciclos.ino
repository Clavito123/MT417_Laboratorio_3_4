#include <Arduino.h>
#include <esp_cpu.h>
#include <freertos/FreeRTOS.h>
#include <freertos/task.h>
#include "ima_adpcm.h"
#include "muestras.h"
#include <string.h>
static int16_t x[IMA_SAMPLES],y[IMA_SAMPLES];
static uint8_t b[IMA_BYTES];
static uint8_t pcmBytes[2*IMA_SAMPLES];
// Baseline PCM: explicit little-endian packing and unpacking; no storage I/O.
static __attribute__((noinline)) void pcmPack(const int16_t *src,uint8_t *dst){for(int k=0;k<IMA_SAMPLES;k++){uint16_t v=(uint16_t)src[k];dst[2*k]=(uint8_t)v;dst[2*k+1]=(uint8_t)(v>>8);}}
static __attribute__((noinline)) void pcmUnpack(const uint8_t *src,int16_t *dst){for(int k=0;k<IMA_SAMPLES;k++){uint16_t v=(uint16_t)src[2*k]|((uint16_t)src[2*k+1]<<8);dst[k]=(int16_t)v;}}
static volatile uint32_t sink=0;
static uint32_t hashBlock(const uint8_t *p){uint32_t h=2166136261u;for(int k=0;k<IMA_BYTES;k++)h=(h^p[k])*16777619u;return h;}
struct Stats {uint64_t sum=0;uint32_t lo=UINT32_MAX,hi=0;void add(uint32_t v){sum+=v;if(v<lo)lo=v;if(v>hi)hi=v;}};
// Explicit prototype: Arduino must not generate it before Stats is declared.
static void report(const char *name,const Stats &s,uint32_t calls);
static void report(const char *name,const Stats &s,uint32_t calls){
  double cps=(double)s.sum/(calls*IMA_SAMPLES);
  Serial.printf("%s,%.4f,%.4f,%.4f,%.6f\n",name,cps,(double)s.lo/IMA_SAMPLES,(double)s.hi/IMA_SAMPLES,100.0*cps*44100/(getCpuFrequencyMhz()*1e6));
}
static void bench(void*){
  const int reps=100;Stats enc,dec,pack,unpack;uint32_t failures=0;
  Serial.printf("P10d CPU_MHz=%u core=%d blocks=%d repetitions=%d samples_per_block=%d\n",getCpuFrequencyMhz(),xPortGetCoreID(),NB,reps,IMA_SAMPLES);
  // Warm-up, verify independently of timed regions.
  for(int i=0;i<NB;i++){memcpy(x,pcm[i],sizeof(x));int idx=initialIndex[i];if(ima_encode(x,b,&idx)||hashBlock(b)!=expectedHash[i]||ima_decode(b,y))failures++;}
  for(int r=0;r<reps;r++){
    for(int i=0;i<NB;i++){
      memcpy(x,pcm[i],sizeof(x));int idx=initialIndex[i];
      uint32_t t=esp_cpu_get_cycle_count();int rc=ima_encode(x,b,&idx);uint32_t dt=esp_cpu_get_cycle_count()-t;enc.add(dt);
      if(rc||hashBlock(b)!=expectedHash[i])failures++;
      t=esp_cpu_get_cycle_count();rc=ima_decode(b,y);dt=esp_cpu_get_cycle_count()-t;dec.add(dt);
      if(rc||y[0]!=x[0])failures++;
      sink^=(uint16_t)y[(r+i)%IMA_SAMPLES];
      t=esp_cpu_get_cycle_count();pcmPack(x,pcmBytes);dt=esp_cpu_get_cycle_count()-t;pack.add(dt);
      t=esp_cpu_get_cycle_count();pcmUnpack(pcmBytes,y);dt=esp_cpu_get_cycle_count()-t;unpack.add(dt);
      if(memcmp(x,y,sizeof(x)))failures++;
      sink^=(uint16_t)y[(r+i)%IMA_SAMPLES];
    }
    vTaskDelay(1);
  }
  Serial.println("mode,mean_cycles_per_sample,min_cycles_per_sample,max_cycles_per_sample,estimated_one_core_percent");
  report("ADPCM_encode",enc,NB*reps);report("ADPCM_decode",dec,NB*reps);
  report("PCM_pack",pack,NB*reps);report("PCM_unpack",unpack,NB*reps);
  Serial.printf("verified_calls=%d failures=%lu checksum=%lu\n",NB*reps,(unsigned long)failures,(unsigned long)sink);
  Serial.println(failures?"FIN P10d ERROR":"FIN P10d OK");vTaskDelete(nullptr);
}
void setup(){Serial.begin(115200);delay(1200);Serial.println("P10d: benchmark digital, sin SD ni I2S. Envie g.");while(true){if(Serial.available()&&Serial.read()=='g')break;delay(20);}if(xTaskCreatePinnedToCore(bench,"p10d",4096,nullptr,2,nullptr,1)!=pdPASS)Serial.println("ERROR: task");}
void loop(){delay(1000);}
