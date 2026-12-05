# Problema 7 Completo — Listo para Integrar en Prism (LaTeX)

Este documento reúne el desarrollo teórico completo, los resultados experimentales definitivos, los códigos corregidos (ESP32 y MATLAB) y el *prompt* de integración para dejar cerrado al 100 % el **Problema 7 (Caracterización del INMP441 y selección de $f_s$)** en tu proyecto de Prism.

---

## 1. Prompt para pegar en Prism (Integración directa)

> **Copia y pega este prompt en Prism junto con el bloque LaTeX de la Sección 2 y las imágenes indicadas:**
>
> "Integra el siguiente contenido del **Problema 7 (Caracterización del INMP441 y selección de $f_s$)** en la Sección 5 (Parte II: Sistema Embebido en ESP32) de nuestro informe `MT417_L34_GRUPO.tex`, reemplazando cualquier versión previa o marcador `\porcompletar` del Problema 7. Mantén la numeración de ecuaciones, tablas y figuras coherente con el resto del documento, enlaza las figuras `fig_p7_3_respuesta_inmp441.png` y `fig_p7_ruido_welch.png` (ya subidas al proyecto), y coloca los códigos finales `p7_inmp441_pruebas.ino`, `p7_3_respuesta_inmp441.m` y `p7_4_ruido_welch.m` en el Apéndice B (`Firmware de la Parte II`) usando `lstlisting` sin modificar ningún valor numérico ni tabla experimental."

---

## 2. Código LaTeX completo del Problema 7 (Sección 5)

```latex
\subsection{Problema 7: Caracterización del INMP441 y selección de $f_s$}

\subsubsection*{7.1 Hoja de datos y justificación de la frecuencia de muestreo}
El micrófono MEMS digital \textbf{INMP441} \cite{inmp441} integra un transductor acústico omnidireccional, un preamplificador, un modulador $\Sigma\Delta$ de 24 bits y un filtro de diezmado con interfaz I$^2$S directa. De acuerdo con su hoja de datos, presenta una respuesta en frecuencia plana entre $60\text{ Hz}$ y $15\text{ kHz}$, una sensibilidad nominal de $-26\text{ dBFS}$ (convención AES17, onda senoidal a plena escala $= 0\text{ dBFS}$) para una presión acústica de referencia de $94\text{ dB SPL}$ ($1\text{ Pa}$ a $1\text{ kHz}$, con tolerancia de $\pm 3\text{ dB}$), una relación señal a ruido (SNR) de $61\text{ dBA}$, un ruido equivalente de entrada (EIN) de $33\text{ dBA SPL}$ y un punto de sobrecarga acústica (AOP) de $120\text{ dB SPL}$. Su reloj de bit \texttt{SCK} opera entre $0.5\text{ MHz}$ y $3.2\text{ MHz}$, lo que en tramas estándar de 64 ciclos por muestra equivale a $f_s \in [7.8,\; 50]\text{ kHz}$.

Para capturar íntegramente la banda útil del sensor hasta $15\text{ kHz}$ sin alias, el teorema de muestreo de Nyquist--Shannon exige $f_s > 30\text{ kHz}$. Operar a $f_s = 16\text{ kHz}$ truncaría la banda útil a $8\text{ kHz}$ y, además, provocaría la degeneración matemática de la sección \textit{high-shelf} de $8\text{ kHz}$ del ecualizador paramétrico del Problema 9 ($\omega_0 = 2\pi f_0/f_s = \pi \implies \sin\omega_0 = 0$). Dado que el estándar de reproducción MP3 también opera a $44.1\text{ kHz}$, se selecciona una \textbf{frecuencia de muestreo unificada de $f_s = 44.1\text{ kHz}$} para todo el sistema embebido (adquisición, filtrado, grabación y reproducción), preservando el ancho de banda completo del INMP441 y evitando reconfiguraciones del reloj I$^2$S en el modo de monitoreo.

\subsubsection*{7.2 Configuración de \texttt{I2S0}, verificación de hardware y bloqueador de DC}
El periférico \texttt{I2S0} del ESP32-WROOM-32 se configuró en modo maestro receptor a $f_s = 44.1\text{ kHz}$ (\texttt{SCK = GPIO32}, \texttt{WS = GPIO33}, \texttt{SD = GPIO35}, con \texttt{L/R} conectado a \texttt{GND} para operar en el canal izquierdo). Cada muestra llega como una palabra de 24 bits en complemento a dos justificada a la izquierda dentro de una ranura de 32 bits; el firmware realiza un desplazamiento aritmético de 8 bits hacia la derecha (\texttt{raw >> 8}) y normaliza por $2^{23}$ a punto flotante simple en $[-1, 1)$.

En la inicialización verificada por Monitor Serie se confirmó el funcionamiento simultáneo de todos los subsistemas a $44.1\text{ kHz}$:
\begin{verbatim}
=== MT417 Parte II - Problema 7 (fs = 44.1 kHz) ===
Heap libre inicial: 315828 bytes
[ESP-DSP] dsps_biquad_f32_ae32: OK (out[2]=0.75)
HPF DC: fc = 20.0 Hz | alpha = 0.997159
[I2S0] INMP441 inicializado a 44100 Hz.
[I2S1] MAX98357A listo a 44100 Hz (en silencio).
[microSD] OK a 8 MHz | Tamaño: 59652 MB
\end{verbatim}
Asimismo, se validó la salida limpia de un tono de $1\text{ kHz}$ por el amplificador \texttt{MAX98357A} (comando \texttt{a}) y la integridad de escritura en la microSD de $64\text{ GB}$ ($59\,652\text{ MB}$ útiles a $8\text{ MHz}$).

Dado que el INMP441 introduce un desplazamiento nativo de componente continua (\texttt{DC\_raw} $\approx -0.056$), se implementa un filtro paso-alto bloqueador de DC de primer orden con frecuencia de corte $f_c = 20.0\text{ Hz}$ (límite inferior audible y por debajo del corte acústico de $60\text{ Hz}$ del micrófono):
\begin{equation}
  H_{\text{DC}}(z) = \alpha\,\frac{1 - z^{-1}}{1 - \alpha z^{-1}}, \qquad
  y[n] = \alpha\big(y[n-1] + x[n] - x[n-1]\big), \qquad
  \alpha = \frac{1}{1 + 2\pi f_c / f_s} = 0.997159. \label{eq:p7_hpf_dc}
\end{equation}

\subsubsection*{7.3 Respuesta en frecuencia medida mediante barrido acústico}
Se realizó un barrido acústico inyectando tonos sinusoidales puros en ocho frecuencias entre $100\text{ Hz}$ y $8\text{ kHz}$ a una distancia fija de $d = 5\text{ cm}$ frente al puerto del INMP441. En cada frecuencia se registró el nivel de presión sonora (SPL) con un sonómetro móvil (Decibel X) y el nivel RMS digital calculado en el ESP32 (comando \texttt{t}). Debido a que el valor RMS de una onda senoidal de amplitud unitaria es $1/\sqrt{2}$ ($-3.0103\text{ dB}$), se aplicó la conversión $+3.0103\text{ dB}$ para expresar las lecturas en dBFS AES17 y compararlas directamente con el nivel esperado por la hoja de datos:
\begin{equation}
  \mathrm{dBFS}_{\text{AES17}} = \mathrm{dBFS}_{\text{RMS}} + 3.0103, \qquad
  \mathrm{dBFS}_{\text{esp}} = -26 + (\mathrm{SPL}_{\text{med}} - 94). \label{eq:p7_aes17}
\end{equation}
La Tabla~\ref{tab:p7_3} y la Figura~\ref{fig:p7_3} resumen los resultados absolutos y relativos normalizados a $1\text{ kHz}$.

\begin{table}[H]
  \centering
  \caption{Caracterización acústica del INMP441 a distancia $d = 5\text{ cm}$ ($f_s = 44.1\text{ kHz}$).}
  \label{tab:p7_3}
  \begin{tabular}{@{}cccccccc@{}}
    \toprule
    $f$ \textbf{(Hz)} & \textbf{SPL (dB)} & \textbf{RMS ESP32} & \textbf{AES17 (dBFS)} & \textbf{Esperado (dBFS)} & \textbf{Desfase (dB)} & \textbf{Rel. med. (dB)} & \textbf{Rel. esp. (dB)} \\
    \midrule
    100  & 62.3  & $-81.1$ & $-78.1$ & $-57.7$ & $-20.4$ & $-36.4$ & $-27.9$ \\
    250  & 64.1  & $-70.8$ & $-67.8$ & $-55.9$ & $-11.9$ & $-26.1$ & $-26.1$ \\
    500  & 75.3  & $-58.2$ & $-55.2$ & $-44.7$ & $-10.5$ & $-13.5$ & $-14.9$ \\
    1000 & 90.2  & $-44.7$ & $-41.7$ & $-29.8$ & $-11.9$ & $0.0$   & $0.0$   \\
    2000 & 84.5  & $-41.3$ & $-38.3$ & $-35.5$ & $-2.8$  & $+3.4$  & $-5.7$  \\
    4000 & 107.2 & $-36.7$ & $-33.7$ & $-12.8$ & $-20.9$ & $+8.0$  & $+17.0$ \\
    6000 & 80.1  & $-44.7$ & $-41.7$ & $-39.9$ & $-1.8$  & $0.0$   & $-10.1$ \\
    8000 & 90.8  & $-48.7$ & $-45.7$ & $-29.2$ & $-16.5$ & $-4.0$  & $+0.6$  \\
    \bottomrule
  \end{tabular}
\end{table}

\begin{figure}[H]
  \centering
  \includegraphics[width=0.90\textwidth]{fig_p7_3_respuesta_inmp441.png}
  \caption{Nivel medido (dBFS AES17) frente al esperado por sensibilidad nominal y respuesta relativa normalizada a $1\text{ kHz}$ del INMP441 a $d = 5\text{ cm}$.}
  \label{fig:p7_3}
\end{figure}

\textbf{Discusión:} en la banda media ($250\text{--}1000\text{ Hz}$), la respuesta relativa del INMP441 reproduce con alta fidelidad la excitación acústica ($0.0\text{ dB}$ de error relativo en $250\text{ Hz}$ y $+1.4\text{ dB}$ en $500\text{ Hz}$), presentando un desfase casi constante de $\approx -11.9\text{ dB}$ atribuible a la falta de calibración absoluta del sonómetro móvil y a la orientación del puerto acústico inferior del MEMS. En $100\text{ Hz}$, la caída adicional de $-8.5\text{ dB}$ relativos responde a la baja radiación del altavoz de prueba, la proximidad al corte inferior del sensor ($60\text{ Hz}$) y la transición del HPF. Entre $2\text{ kHz}$ y $8\text{ kHz}$, al medir en campo cercano ($d = 5\text{ cm}$) con longitudes de onda comparables ($\lambda = 8.6\text{ cm}$ a $4\text{ kHz}$ y $4.3\text{ cm}$ a $8\text{ kHz}$), aparecen interferencias, reflexiones de mesa y diferencias de directividad entre la cápsula del celular y el puerto del INMP441.

\subsubsection*{7.4 Densidad espectral de ruido en silencio (Welch) y ponderación A}
Con el comando \texttt{s} se grabaron exactamente $10.00\text{ s}$ de silencio ambiental en la tarjeta microSD (\texttt{/silencio\_44k.wav}, $882\,044\text{ bytes}$, PCM 16 bits mono a $44.1\text{ kHz}$). En MATLAB se estimó la densidad espectral de potencia (PSD) unilateral mediante el método de Welch (ventana de Hann de 4096 muestras, $50\%$ de solapamiento) y se integró entre $20\text{ Hz}$ y $20\text{ kHz}$ sin ponderación y con la curva de ponderación A (IEC 61672-1). Los resultados se presentan en la Tabla~\ref{tab:p7_4} y la Figura~\ref{fig:p7_4}.

\begin{table}[H]
  \centering
  \caption{Caracterización del ruido propio del INMP441 en silencio ($10.00\text{ s}$, $f_s = 44.1\text{ kHz}$).}
  \label{tab:p7_4}
  \begin{tabular}{@{}lcc@{}}
    \toprule
    \textbf{Métrica ($20\text{ Hz}\text{--}20\text{ kHz}$)} & \textbf{Valor medido} & \textbf{Hoja de datos \cite{inmp441}} \\
    \midrule
    Ruido integrado (plano)            & $-76.45\text{ dBFS}$    & -- \\
    Ruido integrado (ponderación A)    & $-88.51\text{ dBFS(A)}$ & $-87.0\text{ dBFS(A)}$ (nominal) \\
    Ruido equivalente de entrada (EIN) & $31.49\text{ dBA SPL}$  & $33.0\text{ dBA SPL}$ \\
    SNR efectiva (ref. $94\text{ dB SPL}$) & $62.51\text{ dBA}$  & $61.0\text{ dBA}$ \\
    \bottomrule
  \end{tabular}
\end{table}

\begin{figure}[H]
  \centering
  \includegraphics[width=0.90\textwidth]{fig_p7_ruido_welch.png}
  \caption{Densidad espectral de potencia (método de Welch) del silencio de $10.00\text{ s}$ grabado en microSD con el INMP441, sin ponderación y con ponderación A.}
  \label{fig:p7_4}
\end{figure}

\textbf{Discusión:} al aplicar la ponderación A el ruido integrado disminuye $12.06\text{ dB}$ (de $-76.45\text{ dBFS}$ a $-88.51\text{ dBFS(A)}$), evidenciando que el ruido dominante del recinto se concentra en bajas frecuencias (armónicos de red eléctrica de $60/120\text{ Hz}$ y vibraciones estructurales). Por encima de $12\text{ kHz}$ se observa el ascenso característico del modelado de ruido (\textit{noise shaping}) del modulador $\Sigma\Delta$. La SNR efectiva medida ($62.51\text{ dBA}$) supera en $1.51\text{ dB}$ el valor típico de $61.0\text{ dBA}$, cayendo holgadamente dentro de la tolerancia de sensibilidad del fabricante ($\pm 3\text{ dB}$) y confirmando una cadena de adquisición I$^2$S0 libre de interferencias eléctricas significativas.
```

---

## 3. Códigos finales corregidos (Para Apéndice B y respaldo)

### 3.1 Firmware Arduino IDE — `p7_inmp441_pruebas.ino` (Versión definitiva validada)

```cpp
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
```

### 3.2 Script MATLAB Problema 7.3 — `p7_3_respuesta_inmp441.m` (Corregido a $d = 5\text{ cm}$ + AES17)

```matlab
%% MT417 - Parte II - Problema 7.3: Respuesta en frecuencia medida del INMP441 (d = 5 cm)
clc; clear; close all;

distancia_cm = 5;
f            = [100   250   500   1000  2000  4000   6000  8000];
spl_medido   = [62.3  64.1  75.3  90.2  84.5  107.2  80.1  90.8];
rms_medido   = [-81.1 -70.8 -58.2 -44.7 -41.3 -36.7 -44.7 -48.7];

% Conversión de RMS puro a dBFS (AES17: +3.0103 dB)
rms_medido_aes = rms_medido + 3.0103;
dbfs_esperado  = -26 + (spl_medido - 94);
desfase_dB     = rms_medido_aes - dbfs_esperado;

% Respuesta relativa normalizada a 1 kHz
idx_1k            = (f == 1000);
resp_rel_medida   = rms_medido_aes - rms_medido_aes(idx_1k);
resp_rel_esperada = dbfs_esperado  - dbfs_esperado(idx_1k);

fprintf('\n=== RESULTADOS PROBLEMA 7.3 (INMP441, d = %g cm) ===\n', distancia_cm);
fprintf('%6s | %8s | %9s | %10s | %9s | %8s | %8s | %8s\n', ...
    'f (Hz)', 'SPL (dB)', 'RMS(dBFS)', 'AES17(dBFS)', 'Esp(dBFS)', 'Desf(dB)', 'RelM(dB)', 'RelE(dB)');
fprintf('%s\n', repmat('-', 1, 86));
for k = 1:numel(f)
    fprintf('%6d | %8.1f | %9.2f | %10.2f | %9.2f | %8.2f | %8.2f | %8.2f\n', ...
        f(k), spl_medido(k), rms_medido(k), rms_medido_aes(k), ...
        dbfs_esperado(k), desfase_dB(k), resp_rel_medida(k), resp_rel_esperada(k));
end

figure('Color', 'w', 'Position', [100 100 820 560]);
subplot(2,1,1);
semilogx(f, rms_medido_aes, '-o', 'LineWidth', 1.6); hold on;
semilogx(f, dbfs_esperado, '--s', 'LineWidth', 1.6);
grid on; xticks(f); xticklabels(string(f)); xlim([90 9000]);
ylabel('Nivel (dBFS AES17)');
title(sprintf('Problema 7.3: Nivel Medido vs. Esperado INMP441 (d = %g cm)', distancia_cm));
legend('ESP32 + INMP441 (Medido AES17)', 'Esperado (-26 dBFS @ 94 dB SPL)', 'Location', 'southeast');

subplot(2,1,2);
semilogx(f, resp_rel_medida, '-o', 'LineWidth', 1.6); hold on;
semilogx(f, resp_rel_esperada, '--s', 'LineWidth', 1.6);
grid on; xticks(f); xticklabels(string(f)); xlim([90 9000]);
xlabel('Frecuencia (Hz)'); ylabel('Respuesta relativa a 1 kHz (dB)');
legend('Curva medida normalizada', 'Excitación acústica normalizada', 'Location', 'southeast');

exportgraphics(gcf, 'fig_p7_3_respuesta_inmp441.png', 'Resolution', 300);
```

### 3.3 Script MATLAB Problema 7.4 — `p7_4_ruido_welch.m`

```matlab
%% MT417 - Parte II - Problema 7.4: PSD por método de Welch y ruido ponderado A
clc; clear; close all;

[x, fs] = audioread('silencio_44k.wav');
if size(x, 2) > 1
    x = x(:, 1);
end
x = x - mean(x);

% PSD unilateral por método de Welch (ventana Hann 4096, 50% solapamiento)
Nfft = 4096;
[Pxx, f] = pwelch(x, hann(Nfft), Nfft/2, Nfft, fs, 'onesided');

% Curva de ponderación A (IEC 61672-1)
num  = (12194^2) * (f.^4);
den  = (f.^2 + 20.6^2) .* sqrt((f.^2 + 107.7^2) .* (f.^2 + 737.9^2)) .* (f.^2 + 12194^2);
Ra   = num ./ (den + eps);
A_dB = 20*log10(Ra + eps) + 2.00;
WA2  = 10.^(A_dB / 10);

% Integración entre 20 Hz y 20 kHz
idx   = (f >= 20) & (f <= 20000);
P_lin = trapz(f(idx), Pxx(idx));
P_A   = trapz(f(idx), Pxx(idx) .* WA2(idx));

% Conversión a dBFS (AES17) y métricas del INMP441
ruido_dBFS  = 10*log10(P_lin + eps) + 3.0103;
ruido_dBFSA = 10*log10(P_A + eps)   + 3.0103;
EIN_dBA     = ruido_dBFSA + 120;      % 94 dB SPL - (-26 dBFS) = 120 dB
SNR_med_dBA = 94 - EIN_dBA;

figure('Position', [100, 100, 840, 440], 'Color', 'w');
semilogx(f(idx), 10*log10(Pxx(idx) + eps), 'Color', [0.15 0.45 0.75], 'LineWidth', 1.1); hold on;
semilogx(f(idx), 10*log10(Pxx(idx).*WA2(idx) + eps), 'r', 'LineWidth', 1.2);
grid on; xlim([20 20000]);
xlabel('Frecuencia (Hz)'); ylabel('PSD (dB/Hz)');
title(sprintf('Problema 7.4: PSD del Silencio (Welch, f_s = %d Hz)', fs));
legend('PSD sin ponderación', 'PSD con ponderación A', 'Location', 'southwest');
exportgraphics(gcf, 'fig_p7_ruido_welch.png', 'Resolution', 300);

fprintf('\n=== RESULTADOS PROBLEMA 7.4 ===\n');
fprintf('fs = %d Hz | Duracion = %.2f s\n', fs, length(x)/fs);
fprintf('Ruido integrado (20 Hz - 20 kHz, plano)  : %.2f dBFS\n', ruido_dBFS);
fprintf('Ruido integrado (20 Hz - 20 kHz, pond. A): %.2f dBFS(A)\n', ruido_dBFSA);
fprintf('EIN equivalente medido                   : %.2f dBA SPL (datasheet: 33 dBA SPL)\n', EIN_dBA);
fprintf('SNR efectiva medida (ref 94 dB SPL)      : %.2f dBA (datasheet: 61 dBA)\n', SNR_med_dBA);
```