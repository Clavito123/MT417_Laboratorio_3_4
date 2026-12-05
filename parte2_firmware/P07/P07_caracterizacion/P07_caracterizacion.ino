/*
 * MT417 - Laboratorio 3-4 - Parte II: Problema 7 (fs = 44.1 kHz)
 * Hardware: ESP32-WROOM-32, INMP441 (I2S0 RX), MAX98357A (I2S1 TX), microSD (SPI)
 * Entorno: Arduino-ESP32 3.3.13 + esp-dsp nativo
 */
#include <Arduino.h>
#include <SPI.h>
#include <SD.h>
#include <math.h>
#include "driver/i2s.h"
#include "esp_dsp.h"

// Pines verificados del montaje
#define PIN_MIC_SCK   32
#define PIN_MIC_WS    33
#define PIN_MIC_SD    35

#define PIN_SPK_BCLK  27
#define PIN_SPK_LRC   26
#define PIN_SPK_DIN   13

#define PIN_SD_SCK    18
#define PIN_SD_MISO   19
#define PIN_SD_MOSI   23
#define PIN_SD_CS      5

static const uint32_t FS = 44100;
static const int BLK = 512;
static const float FC_DC = 20.0f;

static float hpf_alpha = 0.0f;
static float hpf_x_prev = 0.0f;
static float hpf_y_prev = 0.0f;

static int32_t rx_buf[BLK];
static int16_t tx_buf[BLK];
static int16_t wav_buf[BLK];

static bool sd_ok = false;
static bool modo_tonos = false;

static void write_wav_header(File &f, uint32_t sample_rate, uint32_t data_bytes) {
  uint32_t chunk_size = 36 + data_bytes;
  uint16_t audio_fmt = 1;
  uint16_t num_ch = 1;
  uint16_t bits_per_sample = 16;
  uint32_t byte_rate = sample_rate * num_ch * (bits_per_sample / 8);
  uint16_t block_align = num_ch * (bits_per_sample / 8);

  f.seek(0);
  f.write((const uint8_t *)"RIFF", 4);
  f.write((const uint8_t *)&chunk_size, 4);
  f.write((const uint8_t *)"WAVE", 4);
  f.write((const uint8_t *)"fmt ", 4);
  uint32_t sub1 = 16;
  f.write((const uint8_t *)&sub1, 4);
  f.write((const uint8_t *)&audio_fmt, 2);
  f.write((const uint8_t *)&num_ch, 2);
  f.write((const uint8_t *)&sample_rate, 4);
  f.write((const uint8_t *)&byte_rate, 4);
  f.write((const uint8_t *)&block_align, 2);
  f.write((const uint8_t *)&bits_per_sample, 2);
  f.write((const uint8_t *)"data", 4);
  f.write((const uint8_t *)&data_bytes, 4);
}

static void init_i2s0_mic() {
  i2s_config_t cfg = {
    .mode = (i2s_mode_t)(I2S_MODE_MASTER | I2S_MODE_RX),
    .sample_rate = FS,
    .bits_per_sample = I2S_BITS_PER_SAMPLE_32BIT,
    .channel_format = I2S_CHANNEL_FMT_ONLY_LEFT,
    .communication_format = I2S_COMM_FORMAT_STAND_I2S,
    .intr_alloc_flags = ESP_INTR_FLAG_LEVEL1,
    .dma_buf_count = 8,
    .dma_buf_len = BLK,
    .use_apll = false,
    .tx_desc_auto_clear = false,
    .fixed_mclk = 0
  };
  i2s_pin_config_t pins = {
    .bck_io_num = PIN_MIC_SCK,
    .ws_io_num = PIN_MIC_WS,
    .data_out_num = I2S_PIN_NO_CHANGE,
    .data_in_num = PIN_MIC_SD
  };
  i2s_driver_install(I2S_NUM_0, &cfg, 0, NULL);
  i2s_set_pin(I2S_NUM_0, &pins);
  i2s_zero_dma_buffer(I2S_NUM_0);
  Serial.printf("[I2S0] INMP441 inicializado a %lu Hz.\n", (unsigned long)FS);
}

static void init_i2s1_spk() {
  i2s_config_t cfg = {
    .mode = (i2s_mode_t)(I2S_MODE_MASTER | I2S_MODE_TX),
    .sample_rate = FS,
    .bits_per_sample = I2S_BITS_PER_SAMPLE_16BIT,
    .channel_format = I2S_CHANNEL_FMT_ONLY_LEFT,
    .communication_format = I2S_COMM_FORMAT_STAND_I2S,
    .intr_alloc_flags = ESP_INTR_FLAG_LEVEL1,
    .dma_buf_count = 8,
    .dma_buf_len = BLK,
    .use_apll = false,
    .tx_desc_auto_clear = true,
    .fixed_mclk = 0
  };
  i2s_pin_config_t pins = {
    .bck_io_num = PIN_SPK_BCLK,
    .ws_io_num = PIN_SPK_LRC,
    .data_out_num = PIN_SPK_DIN,
    .data_in_num = I2S_PIN_NO_CHANGE
  };
  i2s_driver_install(I2S_NUM_1, &cfg, 0, NULL);
  i2s_set_pin(I2S_NUM_1, &pins);
  i2s_zero_dma_buffer(I2S_NUM_1);
  Serial.printf("[I2S1] MAX98357A listo a %lu Hz (en silencio).\n", (unsigned long)FS);
}

static void probar_altavoz_1khz() {
  Serial.println(">>> Reproduciendo tono limpio 1 kHz (1.5 s) en MAX98357A...");
  uint32_t total_samples = (uint32_t)(FS * 1.5f);
  uint32_t idx = 0;
  float phase = 0.0f;
  const float dphase = 2.0f * (float)M_PI * 1000.0f / (float)FS;

  while (idx < total_samples) {
    int n = min((uint32_t)BLK, total_samples - idx);
    for (int i = 0; i < n; i++) {
      tx_buf[i] = (int16_t)(0.18f * 32767.0f * sinf(phase));
      phase += dphase;
      if (phase >= 2.0f * (float)M_PI) phase -= 2.0f * (float)M_PI;
    }
    size_t written = 0;
    i2s_write(I2S_NUM_1, tx_buf, n * sizeof(int16_t), &written, portMAX_DELAY);
    idx += n;
  }
  i2s_zero_dma_buffer(I2S_NUM_1);
  Serial.println(">>> Tono finalizado (altavoz en silencio).");
}

static void grabar_silencio_10s() {
  if (!sd_ok) {
    Serial.println("[ERROR] microSD no disponible.");
    return;
  }
  const char *path = "/silencio_44k.wav";
  if (SD.exists(path)) SD.remove(path);
  File f = SD.open(path, FILE_WRITE);
  if (!f) {
    Serial.println("[ERROR] No se pudo crear /silencio_44k.wav");
    return;
  }

  write_wav_header(f, FS, 0);
  const uint32_t total_samples = FS * 10;
  uint32_t written_samples = 0;
  uint32_t t0 = millis();
  Serial.println(">>> Grabando 10 s de silencio en /silencio_44k.wav ...");

  // Descartar 0.2 s iniciales para estabilizar HPF
  size_t br = 0;
  for (int k = 0; k < 18; k++) {
    i2s_read(I2S_NUM_0, rx_buf, sizeof(rx_buf), &br, portMAX_DELAY);
    for (int i = 0; i < BLK; i++) {
      float x = (float)(rx_buf[i] >> 8) / 8388608.0f;
      float y = hpf_alpha * (hpf_y_prev + x - hpf_x_prev);
      hpf_x_prev = x; hpf_y_prev = y;
    }
  }

  while (written_samples < total_samples) {
    i2s_read(I2S_NUM_0, rx_buf, sizeof(rx_buf), &br, portMAX_DELAY);
    int n = min((uint32_t)(br / sizeof(int32_t)), total_samples - written_samples);
    for (int i = 0; i < n; i++) {
      float x = (float)(rx_buf[i] >> 8) / 8388608.0f;
      float y = hpf_alpha * (hpf_y_prev + x - hpf_x_prev);
      hpf_x_prev = x; hpf_y_prev = y;
      if (y > 1.0f) y = 1.0f;
      if (y < -1.0f) y = -1.0f;
      wav_buf[i] = (int16_t)lrintf(y * 32767.0f);
    }
    f.write((const uint8_t *)wav_buf, n * sizeof(int16_t));
    written_samples += n;
  }

  uint32_t data_bytes = written_samples * sizeof(int16_t);
  write_wav_header(f, FS, data_bytes);
  f.close();
  float dt = (millis() - t0) / 1000.0f;
  Serial.printf(">>> LISTO! Guardado %s (%lu bytes) en %.2f s\n",
                path, (unsigned long)(data_bytes + 44), dt);
}

void setup() {
  Serial.begin(115200);
  delay(500);
  Serial.println("\n=== MT417 Parte II - Problema 7 (fs = 44.1 kHz) ===");
  Serial.printf("Heap libre inicial: %u bytes\n", ESP.getFreeHeap());

  // Verificación rápida de esp-dsp
  float coef[5] = { 0.5f, 0.25f, 0.0f, 0.0f, 0.0f };
  float w[2] = { 0.0f, 0.0f };
  float in_t[4] = { 1.0f, 1.0f, 1.0f, 1.0f }, out_t[4] = { 0 };
  dsps_biquad_f32_ae32(in_t, out_t, 4, coef, w);
  Serial.printf("[ESP-DSP] dsps_biquad_f32_ae32: OK (out[2]=%.2f)\n", out_t[2]);

  hpf_alpha = 1.0f / (1.0f + 2.0f * (float)M_PI * FC_DC / (float)FS);
  Serial.printf("HPF DC: fc = %.1f Hz | alpha = %.6f\n", FC_DC, hpf_alpha);

  init_i2s0_mic();
  init_i2s1_spk();

  // Inicialización microSD con descenso automático de frecuencia SPI
  pinMode(PIN_SD_CS, OUTPUT);
  digitalWrite(PIN_SD_CS, HIGH);
  delay(50);
  SPI.begin(PIN_SD_SCK, PIN_SD_MISO, PIN_SD_MOSI, PIN_SD_CS);

  uint32_t freqs[] = { 8000000, 4000000, 1000000 };
  sd_ok = false;
  for (int i = 0; i < 3; i++) {
    if (SD.begin(PIN_SD_CS, SPI, freqs[i])) {
      sd_ok = true;
      Serial.printf("[microSD] OK a %lu MHz | Tamaño: %llu MB\n",
                    (unsigned long)(freqs[i] / 1000000),
                    SD.cardSize() / (1024ULL * 1024ULL));
      break;
    }
    SD.end();
    delay(50);
  }
  if (!sd_ok) {
    Serial.println("[microSD] NO DETECTADA (revisa pin CS y formato FAT32)");
  }

  Serial.println("\nComandos por Monitor Serie (fs = 44100 Hz):");
  Serial.println("  a -> Probar altavoz MAX98357A (tono limpio 1 kHz, 1.5 s)");
  Serial.println("  t -> Activar/pausar medidor de tonos dBFS       [P7.3]");
  Serial.println("  s -> Grabar 10 s silencio a /silencio_44k.wav   [P7.4]");
}

void loop() {
  if (Serial.available()) {
    char c = Serial.read();
    if (c == 'a' || c == 'A') {
      modo_tonos = false;
      probar_altavoz_1khz();
    } else if (c == 't' || c == 'T') {
      modo_tonos = !modo_tonos;
      Serial.printf(">>> Medidor de tonos: %s\n", modo_tonos ? "ACTIVO" : "PAUSADO");
    } else if (c == 's' || c == 'S') {
      modo_tonos = false;
      grabar_silencio_10s();
    }
  }

  if (modo_tonos) {
    size_t br = 0;
    double sum_dc = 0.0, sum_sq = 0.0;
    float peak = 0.0f;
    const int blocks_avg = 20; // ~232 ms por lectura
    for (int b = 0; b < blocks_avg; b++) {
      i2s_read(I2S_NUM_0, rx_buf, sizeof(rx_buf), &br, portMAX_DELAY);
      int n = br / sizeof(int32_t);
      for (int i = 0; i < n; i++) {
        float x = (float)(rx_buf[i] >> 8) / 8388608.0f;
        sum_dc += x;
        float y = hpf_alpha * (hpf_y_prev + x - hpf_x_prev);
        hpf_x_prev = x; hpf_y_prev = y;
        sum_sq += (double)y * (double)y;
        float ay = fabsf(y);
        if (ay > peak) peak = ay;
      }
    }
    int total_n = blocks_avg * BLK;
    float dc_raw = (float)(sum_dc / total_n);
    float rms = sqrtf((float)(sum_sq / total_n) + 1e-18f);
    float rms_dbfs = 20.0f * log10f(rms);
    float peak_dbfs = 20.0f * log10f(peak + 1e-9f);
    Serial.printf("DC_raw: %+.5f | RMS: %6.2f dBFS | Peak: %6.2f dBFS\n",
                  dc_raw, rms_dbfs, peak_dbfs);
  } else {
    delay(20);
  }
}
