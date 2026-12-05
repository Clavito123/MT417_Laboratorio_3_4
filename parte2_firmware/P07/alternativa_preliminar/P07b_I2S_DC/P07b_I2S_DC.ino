#include <Arduino.h>
#include <driver/i2s_std.h>
#include <math.h>

constexpr uint32_t FS = 48000;
constexpr float FC = 10.0f;
constexpr size_t FRAMES = 240;
constexpr gpio_num_t PIN_SCK = GPIO_NUM_32;
constexpr gpio_num_t PIN_WS = GPIO_NUM_33;
constexpr gpio_num_t PIN_SD = GPIO_NUM_35;
static int32_t rx[2 * FRAMES];
static i2s_chan_handle_t mic = nullptr;
static float a, b;
static float xPrev = 0, yPrev = 0;
static uint32_t n = 0, clips = 0, errors = 0;
static float sumX = 0, sumY = 0, sqX = 0, sqY = 0;
static float peak = 0;

float highpass(float x, float &xp, float &yp) {
  float y = a * yp + b * (x - xp);
  xp = x;
  yp = y;
  return y;
}

void requireOK(esp_err_t err, const char *step) {
  if (err == ESP_OK) return;
  Serial.printf("ERROR %s: %s\n", step, esp_err_to_name(err));
  while (true) delay(1000);
}

void setup() {
  Serial.begin(115200);
  delay(500);
  const float k = tanf(PI * FC / FS);
  a = (1.0f - k) / (1.0f + k);
  b = 1.0f / (1.0f + k);
  Serial.println("P07b | I2S0 RX | INMP441 | canal izquierdo");
  Serial.printf("Fs=%lu Hz, fc=%.1f Hz, a=%.9f, b=%.9f\n", (unsigned long)FS, FC, a, b);

  // Ensayo digital de escalon, no medicion acustica; estados independientes.
  float xp = 0, yp = 0;
  float first = highpass(0.25f, xp, yp);
  for (uint32_t i = 1; i < FS; ++i) highpass(0.25f, xp, yp);
  Serial.printf("AUTOPRUEBA_DC: entrada=0.25, salida_inicial=%.8f, salida_final=%.9g\n", first, yp);

  i2s_chan_config_t channel = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_0, I2S_ROLE_MASTER);
  channel.dma_desc_num = 8;
  channel.dma_frame_num = FRAMES;
  requireOK(i2s_new_channel(&channel, nullptr, &mic), "crear I2S0");
  i2s_std_config_t cfg = {};
  cfg.clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(FS);
  cfg.slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_32BIT, I2S_SLOT_MODE_STEREO);
  cfg.slot_cfg.slot_mask = I2S_STD_SLOT_BOTH;
  cfg.gpio_cfg.mclk = I2S_GPIO_UNUSED;
  cfg.gpio_cfg.bclk = PIN_SCK;
  cfg.gpio_cfg.ws = PIN_WS;
  cfg.gpio_cfg.dout = I2S_GPIO_UNUSED;
  cfg.gpio_cfg.din = PIN_SD;
  requireOK(i2s_channel_init_std_mode(mic, &cfg), "configurar I2S0");
  requireOK(i2s_channel_enable(mic), "habilitar I2S0");
  // El microfono entrega ceros durante el arranque. Consumir 250 ms de DMA.
  for (int i = 0; i < 50; ++i) {
    size_t bytes = 0;
    requireOK(i2s_channel_read(mic, rx, sizeof(rx), &bytes, 1000), "arranque RX");
    if (bytes != sizeof(rx)) { Serial.println("ERROR lectura inicial incompleta"); while (true) delay(1000); }
  }
  Serial.println("I2S0 listo. Estadisticas por 48000 muestras utiles.");
  Serial.println("N,media_x,media_y,rms_x,rms_y,pico_x,clips,errores_lectura_acumulados");
}

void loop() {
  size_t bytes = 0;
  esp_err_t err = i2s_channel_read(mic, rx, sizeof(rx), &bytes, 1000);
  if (err != ESP_OK || bytes != sizeof(rx)) {
    ++errors;
    Serial.printf("ERROR_RX: %s, bytes=%u\n", esp_err_to_name(err), (unsigned)bytes);
    // No mezclar intervalos discontinuos en una misma estadistica.
    n = clips = 0; sumX = sumY = sqX = sqY = 0; peak = 0; xPrev = yPrev = 0;
    return;
  }
  for (size_t i = 0; i < bytes / sizeof(int32_t); i += 2) {
    int32_t s24 = rx[i] >> 8;  // GCC Xtensa: desplazamiento aritmetico
    float x = (float)s24 / 8388608.0f;
    float y = highpass(x, xPrev, yPrev);
    sumX += x; sumY += y;
    sqX += x * x; sqY += y * y;
    if (fabsf(x) > peak) peak = fabsf(x);
    if (s24 == -8388608 || s24 == 8388607) ++clips;
    if (++n == FS) {
      Serial.printf("%lu,%.9g,%.9g,%.9g,%.9g,%.9g,%lu,%lu\n",
        (unsigned long)n, sumX/n, sumY/n, sqrtf(sqX/n), sqrtf(sqY/n),
        peak, (unsigned long)clips, (unsigned long)errors);
      n = clips = 0; sumX = sumY = sqX = sqY = 0; peak = 0;
    }
  }
}
