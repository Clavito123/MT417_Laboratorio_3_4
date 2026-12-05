#include <Arduino.h>
#include <SPI.h>
#include <SD.h>
#include <driver/i2s_std.h>
#include <esp_timer.h>
#include <esp_attr.h>
#include <esp_heap_caps.h>
#include <freertos/FreeRTOS.h>
#include <freertos/queue.h>
#include <freertos/task.h>
#include <math.h>
#include <string.h>

// MT417 P10(a): prueba independiente, PCM mono 16 bit.
constexpr uint32_t SAMPLE_RATE=44100, SECONDS=60, NS=SAMPLE_RATE*SECONDS;
constexpr size_t B=4096, S=B/2, CHUNK=256, POOL=16;
constexpr size_t NB=(NS+S-1)/S;
constexpr uint8_t END=255;
constexpr int PIN_SD_CS=5, PIN_SD_SCK=18, PIN_SD_MISO=19, PIN_SD_MOSI=23;
constexpr float ALPHA=1.0f/(1.0f+2.0f*PI*20.0f/SAMPLE_RATE);
static_assert((B%512)==0 && (NS*2)%B==4064, "Revisar JUNK final si cambia Fs o duracion");
struct Block { alignas(4) uint8_t data[B]; uint16_t pcmBytes; };
struct Row { uint32_t t_us, write_us, flush_us, total_us; uint16_t pcm, used; };
static Block pool[POOL];
static Row rows[NB];
alignas(4) static int32_t raw[2*CHUNK];
static uint8_t header[512];
static QueueHandle_t freeQ, readyQ;
static i2s_chan_handle_t rx=nullptr;
static volatile uint32_t dmaOverflows=0;
static uint32_t captured=0, readErrors=0, poolFull=0, maxUsed=0, clips=0, nRows=0;
static int64_t tCapture=0, tEndCapture=0;
static bool producerOK=false;
static char wavName[24], csvName[24], txtName[24];

static void le16(uint8_t* p,uint16_t v){p[0]=v; p[1]=v>>8;}
static void le32(uint8_t* p,uint32_t v){for(int i=0;i<4;i++)p[i]=v>>(8*i);}
static void tag(uint8_t* p,const char* s){memcpy(p,s,4);}
// JUNK makes audio start at byte 512; RIFF size includes all chunks.
static void makeHeader(uint32_t pcm, uint32_t fileBytes){
  memset(header,0,sizeof(header)); tag(header,"RIFF"); le32(header+4,fileBytes-8);
  tag(header+8,"WAVE"); tag(header+12,"fmt "); le32(header+16,16);
  le16(header+20,1); le16(header+22,1); le32(header+24,SAMPLE_RATE);
  le32(header+28,SAMPLE_RATE*2); le16(header+32,2); le16(header+34,16);
  tag(header+36,"JUNK"); le32(header+40,460);
  tag(header+504,"data"); le32(header+508,pcm);
}
static bool IRAM_ATTR overflowCB(i2s_chan_handle_t, i2s_event_data_t*, void*){
  ++dmaOverflows; return false;
}
static bool initI2S(){
  i2s_chan_config_t c=I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_0,I2S_ROLE_MASTER);
  c.dma_desc_num=8; c.dma_frame_num=CHUNK;
  if(i2s_new_channel(&c,nullptr,&rx)!=ESP_OK)return false;
  i2s_std_config_t s={};
  s.clk_cfg=I2S_STD_CLK_DEFAULT_CONFIG(SAMPLE_RATE);
  s.slot_cfg=I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_32BIT,I2S_SLOT_MODE_STEREO);
  s.slot_cfg.slot_mask=I2S_STD_SLOT_BOTH;
  s.gpio_cfg.mclk=I2S_GPIO_UNUSED; s.gpio_cfg.bclk=GPIO_NUM_32;
  s.gpio_cfg.ws=GPIO_NUM_33; s.gpio_cfg.dout=I2S_GPIO_UNUSED; s.gpio_cfg.din=GPIO_NUM_35;
  if(i2s_channel_init_std_mode(rx,&s)!=ESP_OK)return false;
  i2s_event_callbacks_t cb={}; cb.on_recv_q_ovf=overflowCB;
  return i2s_channel_register_event_callback(rx,&cb,nullptr)==ESP_OK;
}
static bool readFrames(size_t n){
  size_t got=0, need=n*2*sizeof(int32_t);
  return i2s_channel_read(rx,raw,need,&got,1000)==ESP_OK && got==need;
}
static void capture(void*){
  bool enabled=i2s_channel_enable(rx)==ESP_OK;
  bool ok=enabled;
  // Discard startup (24*256/44100 = 139 ms) before the measured capture.
  for(int i=0;ok && i<24;i++)if(!readFrames(CHUNK)){++readErrors;ok=false;}
  dmaOverflows=0;
  float xp=0,yp=0;
  tCapture=esp_timer_get_time();
  while(ok && captured<NS){
    uint8_t id;
    if(xQueueReceive(freeQ,&id,0)!=pdTRUE){++poolFull;ok=false;break;}
    uint32_t used=POOL-uxQueueMessagesWaiting(freeQ);
    if(used>maxUsed)maxUsed=used;
    Block& p=pool[id];
    size_t count=(NS-captured<S)?NS-captured:S, done=0;
    while(done<count){
      size_t n=(count-done<CHUNK)?count-done:CHUNK;
      if(!readFrames(n)){++readErrors;ok=false;break;}
      for(size_t i=0;i<n;i++){
        // Philips stereo, L/R=GND: retain first (left) slot.
        int32_t v=raw[2*i]>>8;
        float x=(float)v/8388608.0f;
        float y=ALPHA*(yp+x-xp); xp=x; yp=y;
        long q=lroundf(y*32768.0f);
        if(q>32767){q=32767;++clips;} else if(q< -32768){q=-32768;++clips;}
        le16(p.data+2*(done+i),(uint16_t)(int16_t)q);
      }
      done+=n;
    }
    if(!ok){xQueueSend(freeQ,&id,portMAX_DELAY);break;}
    p.pcmBytes=2*count;
    // The last 32 bytes are a valid RIFF JUNK chunk, not extra audio.
    if(p.pcmBytes<B){
      size_t left=B-p.pcmBytes;
      memset(p.data+p.pcmBytes,0,left); tag(p.data+p.pcmBytes,"JUNK");
      le32(p.data+p.pcmBytes+4,left-8);
    }
    captured+=count;
    xQueueSend(readyQ,&id,portMAX_DELAY);
  }
  tEndCapture=esp_timer_get_time();
  if(enabled && i2s_channel_disable(rx)!=ESP_OK){++readErrors;ok=false;}
  producerOK=ok && captured==NS && dmaOverflows==0;
  uint8_t end=END; xQueueSend(readyQ,&end,portMAX_DELAY); vTaskDelete(nullptr);
}
static bool chooseNames(){
  for(int i=0;i<100;i++){
    snprintf(wavName,sizeof(wavName),"/P10A%02d.WAV",i);
    snprintf(csvName,sizeof(csvName),"/P10A%02d.CSV",i);
    snprintf(txtName,sizeof(txtName),"/P10A%02d.TXT",i);
    if(!SD.exists(wavName)&&!SD.exists(csvName)&&!SD.exists(txtName))return true;
  }return false;
}
static void runTest(){
  if(!chooseNames()){Serial.println("ERROR: no hay nombres libres");return;}
  File wav=SD.open(wavName,FILE_WRITE);
  if(!wav){Serial.println("ERROR: crear WAV");return;}
  makeHeader(0,512);
  if(wav.write(header,sizeof(header))!=sizeof(header)){wav.close();Serial.println("ERROR: cabecera");return;}
  wav.flush();
  freeQ=xQueueCreate(POOL,sizeof(uint8_t)); readyQ=xQueueCreate(POOL+1,sizeof(uint8_t));
  if(!freeQ||!readyQ){wav.close();Serial.println("ERROR: colas");return;}
  for(uint8_t i=0;i<POOL;i++)xQueueSend(freeQ,&i,0);
  Serial.printf("INICIO %s Fs=%lu; bloque=%u; pool=%u bytes. Espere FIN.\n",wavName,(unsigned long)SAMPLE_RATE,(unsigned)B,(unsigned)(POOL*B));
  Serial.printf("Heap libre=%u; mayor bloque=%u\n",ESP.getFreeHeap(),(unsigned)heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL|MALLOC_CAP_8BIT));
  if(xTaskCreatePinnedToCore(capture,"p10a_rx",4096,nullptr,5,nullptr,0)!=pdPASS){wav.close();Serial.println("ERROR: tarea RX");return;}
  bool ioOK=true; uint32_t writtenPCM=0, maxUs=0; uint64_t sumUs=0;
  for(;;){
    uint8_t id; xQueueReceive(readyQ,&id,portMAX_DELAY); if(id==END)break;
    if(ioOK){
      uint16_t used=POOL-uxQueueMessagesWaiting(freeQ);
      int64_t t=esp_timer_get_time(); size_t nw=wav.write(pool[id].data,B);
      int64_t mid=esp_timer_get_time(); wav.flush(); int64_t end=esp_timer_get_time();
      uint32_t dt=end-t;
      rows[nRows++]={(uint32_t)(t-tCapture),(uint32_t)(mid-t),(uint32_t)(end-mid),dt,pool[id].pcmBytes,used};
      if(dt>maxUs)maxUs=dt; sumUs+=dt;
      if(nw!=B)ioOK=false; else writtenPCM+=pool[id].pcmBytes;
    }
    xQueueSend(freeQ,&id,portMAX_DELAY);
  }
  for(uint32_t i=0;i<nRows;i++)if(rows[i].used>maxUsed)maxUsed=rows[i].used;
  bool valid=producerOK&&ioOK&&writtenPCM==NS*2&&nRows==NB;
  int64_t tc=esp_timer_get_time();
  if(valid){
    makeHeader(writtenPCM,512+NB*B);
    if(!wav.seek(0)||wav.write(header,512)!=512)valid=false;
    wav.flush();
  }
  wav.close(); uint32_t closeUs=esp_timer_get_time()-tc;
  // Reopen to check length and finalized RIFF/data sizes.
  File verify=SD.open(wavName,FILE_READ);
  if(!verify)valid=false;
  else {if(verify.size()!=512+NB*B||verify.read(header,512)!=512)valid=false;
    uint32_t ds=(uint32_t)header[508]|((uint32_t)header[509]<<8)|((uint32_t)header[510]<<16)|((uint32_t)header[511]<<24);
    if(ds!=NS*2)valid=false;verify.close();}
  File csv=SD.open(csvName,FILE_WRITE);
  bool csvOK=(bool)csv;
  if(csv){
    csvOK=csv.println("block,t_us,pcm_bytes,write_us,flush_us,total_us,pool_used")>0;
    for(uint32_t i=0;i<nRows;i++){const Row& r=rows[i];
      if(csv.printf("%lu,%lu,%u,%lu,%lu,%lu,%u\n",(unsigned long)i+1,(unsigned long)r.t_us,r.pcm,(unsigned long)r.write_us,(unsigned long)r.flush_us,(unsigned long)r.total_us,r.used)==0)csvOK=false;
    }csv.close();
  }
  char summary[650];
  snprintf(summary,sizeof(summary),"valid=%d\nfs=%lu\nseconds=%lu\nblock_bytes=%u\npool_blocks=%u\ncaptured_samples=%lu\nwritten_pcm_bytes=%lu\nblocks=%lu\nread_errors=%lu\ndma_overflows=%lu\npool_full=%lu\nmax_pool_used=%lu\nclips=%lu\nmax_total_us=%lu\nmean_total_us=%.3f\ncapture_wall_us=%lld\nheader_close_us=%lu\ncsv_ok=%d\n",
    valid&&csvOK,(unsigned long)SAMPLE_RATE,(unsigned long)SECONDS,(unsigned)B,(unsigned)POOL,(unsigned long)captured,(unsigned long)writtenPCM,(unsigned long)nRows,(unsigned long)readErrors,(unsigned long)dmaOverflows,(unsigned long)poolFull,(unsigned long)maxUsed,(unsigned long)clips,(unsigned long)maxUs,nRows?(double)sumUs/nRows:0.0,(long long)(tEndCapture-tCapture),(unsigned long)closeUs,csvOK);
  File txt=SD.open(txtName,FILE_WRITE); bool txtOK=false;
  if(txt){txtOK=txt.print(summary)==strlen(summary);txt.close();}
  Serial.print(summary);
  Serial.printf("FIN %s %s %s | %s\n",wavName,csvName,txtName,valid&&csvOK&&txtOK?"OK":"INVALIDO: no usar como prueba completa");
  vQueueDelete(freeQ);vQueueDelete(readyQ); SD.end();
}
void setup(){
  Serial.begin(115200);delay(1000);
  Serial.println("P10a - WAV PCM mono. Envie g para iniciar una prueba de 60 s.");
  while(true){if(Serial.available()&&Serial.read()=='g')break;delay(20);}
  pinMode(PIN_SD_CS,OUTPUT);digitalWrite(PIN_SD_CS,HIGH); SPI.begin(PIN_SD_SCK,PIN_SD_MISO,PIN_SD_MOSI,PIN_SD_CS);
  if(!SD.begin(PIN_SD_CS,SPI,4000000)||SD.cardType()==CARD_NONE){Serial.println("ERROR: SD no montada");return;}
  if(!initI2S()){Serial.println("ERROR: I2S init");return;}
  runTest(); if(rx){i2s_del_channel(rx);rx=nullptr;}
  Serial.println("Prueba terminada. Reinicie EN para otra prueba. Retire SD solo sin alimentacion.");
}
void loop(){delay(1000);}
