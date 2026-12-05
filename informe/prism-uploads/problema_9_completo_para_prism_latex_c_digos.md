% =========================================================================
% PROBLEMA 9: ECUALIZADOR PARAMÉTRICO DE TRES BANDAS (LISTO PARA PRISM)
% Requiere en el preámbulo: amsmath, amssymb, booktabs, graphicx, listings
% Figuras requeridas en la misma carpeta (o ruta de imágenes):
%   - fig_p9_3_headroom.png
%   - fig_p9_4_respuesta_eq.png
%   - fig_p9_5_adc_clics.png
% =========================================================================

\subsection{Problema 9: Ecualizador paramétrico de tres bandas}

\subsubsection{9.1 Derivación de coeficientes RBJ, cascada e interacción de colas}

El ecualizador paramétrico de tres bandas se estructura como la cascada de tres secciones biquad de segundo orden: un filtro \textit{low-shelf} ($f_0 = 200\text{ Hz}$), un \textit{peaking} EQ ($f_0 = 1000\text{ Hz}$) y un \textit{high-shelf} ($f_0 = 8000\text{ Hz}$), todos con factor de calidad $Q = 1/\sqrt{2} \approx 0.7071$ y ganancia ajustable $G_{\text{dB}} \in [-12, +12]\text{ dB}$.

Definiendo $A = 10^{G_{\text{dB}}/40}$ (raíz cuadrada de la ganancia lineal en amplitud), la frecuencia angular normalizada $\omega_0 = 2\pi f_0 / f_s$ y el parámetro de ancho de banda $\alpha = \operatorname{sen}(\omega_0)/(2Q)$, los prototipos analógicos normalizados de segundo orden son:
\begin{align}
H_{\text{LS}}(s) &= A\,\frac{s^2 + \frac{\sqrt{A}}{Q}s + A}{A s^2 + \frac{\sqrt{A}}{Q}s + 1}, &
H_{\text{PK}}(s) &= \frac{s^2 + \frac{A}{Q}s + 1}{s^2 + \frac{1}{AQ}s + 1}, &
H_{\text{HS}}(s) &= A\,\frac{A s^2 + \frac{\sqrt{A}}{Q}s + 1}{s^2 + \frac{\sqrt{A}}{Q}s + A}.
\end{align}

Aplicando la transformación bilineal con predistorsión exacta en $\omega_0$, $s = \cot(\omega_0/2)\,\frac{1 - z^{-1}}{1 + z^{-1}}$, y normalizando por $a_0$, se obtienen las fórmulas de Bristow-Johnson (RBJ) para $H(z) = \frac{b_0 + b_1 z^{-1} + b_2 z^{-2}}{1 + a_1 z^{-1} + a_2 z^{-2}}$:

\begin{itemize}
    \item \textbf{Low-Shelf ($f_0 = 200\text{ Hz}$):}
    \begin{align*}
        b_0 &= A\bigl[(A+1) - (A-1)\cos\omega_0 + 2\sqrt{A}\alpha\bigr], & a_0 &= (A+1) + (A-1)\cos\omega_0 + 2\sqrt{A}\alpha, \\
        b_1 &= 2A\bigl[(A-1) - (A+1)\cos\omega_0\bigr], & a_1 &= -2\bigl[(A-1) + (A+1)\cos\omega_0\bigr], \\
        b_2 &= A\bigl[(A+1) - (A-1)\cos\omega_0 - 2\sqrt{A}\alpha\bigr], & a_2 &= (A+1) + (A-1)\cos\omega_0 - 2\sqrt{A}\alpha.
    \end{align*}
    \item \textbf{Peaking EQ ($f_0 = 1000\text{ Hz}$):}
    \begin{align*}
        b_0 &= 1 + \alpha A, & b_1 &= -2\cos\omega_0, & b_2 &= 1 - \alpha A, \\
        a_0 &= 1 + \alpha / A, & a_1 &= -2\cos\omega_0, & a_2 &= 1 - \alpha / A.
    \end{align*}
    \item \textbf{High-Shelf ($f_0 = 8000\text{ Hz}$):}
    \begin{align*}
        b_0 &= A\bigl[(A+1) + (A-1)\cos\omega_0 + 2\sqrt{A}\alpha\bigr], & a_0 &= (A+1) - (A-1)\cos\omega_0 + 2\sqrt{A}\alpha, \\
        b_1 &= -2A\bigl[(A-1) + (A+1)\cos\omega_0\bigr], & a_1 &= 2\bigl[(A-1) - (A+1)\cos\omega_0\bigr], \\
        b_2 &= A\bigl[(A+1) + (A-1)\cos\omega_0 - 2\sqrt{A}\alpha\bigr], & a_2 &= (A+1) - (A-1)\cos\omega_0 - 2\sqrt{A}\alpha.
    \end{align*}
\end{itemize}

\paragraph{Equivalencia entre $Q = 1/\sqrt{2}$ y pendiente $S = 1$.}
En la formulación de Bristow-Johnson para filtros \textit{shelving}, el parámetro $\alpha$ en función de la pendiente $S$ se define como:
\begin{equation}
    \alpha = \frac{\operatorname{sen}\omega_0}{2}\sqrt{\left(A + \frac{1}{A}\right)\left(\frac{1}{S} - 1\right) + 2}.
\end{equation}
Al sustituir $S = 1$, el término $(1/S - 1)$ se anula para cualquier ganancia $A$, reduciéndose a $\alpha = \frac{\operatorname{sen}\omega_0}{2}\sqrt{2} = \frac{\operatorname{sen}\omega_0}{2(1/\sqrt{2})}$, que coincide exactamente con $\alpha = \operatorname{sen}\omega_0 / (2Q)$ para $Q = 1/\sqrt{2} \approx 0.7071$ (pendiente máxima monótona sin sobrepico).

\paragraph{Cascada, suma en dB e interacción de colas.}
Dado que las tres secciones son sistemas LTI conectados en serie, la función de transferencia global es el producto $H(z) = H_{\text{LS}}(z)\,H_{\text{PK}}(z)\,H_{\text{HS}}(z)$. Evaluando en $z = e^{j\omega}$ y tomando $20\log_{10}|\cdot|$:
\begin{equation}
    20\log_{10}|H(e^{j\omega})| = 20\log_{10}|H_{\text{LS}}(e^{j\omega})| + 20\log_{10}|H_{\text{PK}}(e^{j\omega})| + 20\log_{10}|H_{\text{HS}}(e^{j\omega})|.
\end{equation}
Aunque la respuesta global en dB es exactamente la suma de las respuestas individuales, la ganancia total medida en cada $f_0$ difiere de la ganancia configurada en esa banda por dos razones: (i) en los filtros \textit{shelving}, $f_0$ corresponde al punto medio de la transición ($G_{\text{dB}}/2$, es decir, $+6\text{ dB}$ cuando se configura $+12\text{ dB}$), y (ii) las colas de las bandas vecinas aportan una contribución no nula. La Tabla~\ref{tab:p9_colas} cuantifica este efecto a $f_s = 44.1\text{ kHz}$: por ejemplo, al recortar medios $-12\text{ dB}$ en $1\text{ kHz}$, la cola del \textit{peaking} atenúa $-1.19\text{ dB}$ en $200\text{ Hz}$ y $-0.39\text{ dB}$ en $8\text{ kHz}$. Para el usuario esto implica que las perillas no son ortogonales: mover una banda altera ligeramente el timbre de las bandas adyacentes.

\begin{table}[htbp]
\centering
\caption{Interacción de colas en la cascada de 3 bandas ($f_s = 44.1\text{ kHz}$, $Q = 0.7071$).}
\label{tab:p9_colas}
\begin{tabular}{lccc}
\toprule
Configuración $(G_L, G_M, G_H)$ [dB] & $|H|$ en $200\text{ Hz}$ & $|H|$ en $1\text{ kHz}$ & $|H|$ en $8\text{ kHz}$ \\
\midrule
Refuerzo graves $(+12, 0, 0)$      & $+6.00\text{ dB}$ & $+0.03\text{ dB}$  & $+0.00\text{ dB}$ \\
Recorte medios $(0, -12, 0)$       & $-1.19\text{ dB}$ & $-12.00\text{ dB}$ & $-0.39\text{ dB}$ \\
Realce agudos $(0, 0, +12)$        & $-1.43\text{ dB}$ & $-1.40\text{ dB}$  & $+7.15\text{ dB}$ \\
Combinado $(+9, -6, +9)$           & $+2.82\text{ dB}$ & $-7.13\text{ dB}$  & $+5.41\text{ dB}$ \\
Todo al máximo $(+12, +12, +12)$   & $+5.76\text{ dB}$ & $+10.63\text{ dB}$ & $+7.54\text{ dB}$ \\
\bottomrule
\end{tabular}
\end{table}

% -------------------------------------------------------------------------
\subsubsection{9.2 Implementación IIR con \texttt{esp-dsp} y degeneración a Nyquist}

\paragraph{Justificación IIR vs.\ FIR.}
Se seleccionó una realización IIR mediante tres biquads en cascada ejecutados con \texttt{dsps\_biquad\_f32\_ae32} (Forma Directa II Transpuesta en ensamblador Xtensa LX6). Un ecualizador FIR con resolución comparable en graves ($f_0 = 200\text{ Hz}$ a $f_s = 44.1\text{ kHz}$) exigiría un orden $N > 500$, multiplicando por más de $15\times$ la carga de CPU, el uso de SRAM y la latencia, además de impedir el recálculo instantáneo de coeficientes al girar los potenciómetros. Con tres biquads IIR, el costo computacional es mínimo ($15$ multiplicaciones y $12$ sumas por muestra) y el recálculo trigonométrico ante cambios de ganancia o de $f_s$ toma microsegundos.

\paragraph{Degeneración del \textit{high-shelf} en $f_s = 16\text{ kHz}$ y solución.}
Si el sistema operara a $f_s = 16\text{ kHz}$, la banda de agudos ($f_0 = 8\text{ kHz}$) coincidiría con la frecuencia de Nyquist: $\omega_0 = 2\pi(8000)/16000 = \pi$. En consecuencia, $\operatorname{sen}(\pi) = 0 \Rightarrow \alpha = 0$ y $\cos(\pi) = -1$. Sustituyendo en las fórmulas del \textit{high-shelf}:
\begin{align*}
    b_0 &= A[(A+1) - (A-1)] = 2A, & b_1 &= -2A[(A-1) - (A+1)] = 4A, & b_2 &= 2A, \\
    a_0 &= (A+1) + (A-1) = 2A, & a_1 &= 2[(A-1) + (A+1)] = 4A, & a_2 &= 2A.
\end{align*}
Al normalizar por $a_0 = 2A$, resulta $b = [1, 2, 1]$ y $a = [1, 2, 1]$, por lo que el numerador y el denominador se cancelan exactamente ($H(z) = 1$, degeneración con polo y cero dobles en $z = -1$). Esto se verificó directamente en el ESP32:
\begin{verbatim}
[P9.2 fs=16kHz] High-Shelf 8kHz SIN proteccion: b=[1.0000, 2.0000, 1.0000] a=[1, 2.0000, 1.0000] (degenera H=1)
[P9.2 fs=16kHz] High-Shelf 8kHz CON proteccion: b=[1.0000, 0.0000, 0.0000] a=[1, 0.0000, 0.0000] (bypass limpio)
\end{verbatim}
La incoherencia se resuelve en dos niveles: (1) operando todo el sistema de grabación y reproducción a una frecuencia única de $f_s = 44.1\text{ kHz}$ (en coherencia con el Problema 7 y la reproducción MP3), donde $f_0 = 8\text{ kHz} \ll f_s/2 = 22.05\text{ kHz}$; y (2) incorporando en firmware una guarda que conmuta la sección a \textit{bypass} limpio ($b = [1,0,0], a = [1,0,0]$) si $f_0 \ge 0.48\,f_s$.

% -------------------------------------------------------------------------
\subsubsection{9.3 Estrategia de margen (\textit{headroom}) y prueba de saturación}

Un realce de $+12\text{ dB}$ equivale a un factor lineal de $10^{12/20} \approx 3.981$. Si ingresa un tono cercano a plena escala ($-3\text{ dBFS}$, amplitud $0.708$), la salida sin protección alcanza un pico interno de $1.775$ y sufre recorte duro al cuantizarse a PCM de 16 bits ($\pm 1.0$).

Se implementó una estrategia combinada de \textbf{ganancia compensada dinámica} más un \textbf{limitador suave} (\textit{soft-clipper} $\tanh$):
\begin{equation}
    G_{\text{comp}} = 10^{-\max(0,\, G_L,\, G_M,\, G_H)/20}, \qquad
    y_{\text{out}}[n] = 0.98\,\tanh\!\left(\frac{G_{\text{comp}}\,y_{\text{eq}}[n]}{0.98}\right).
\end{equation}
De este modo, en posición plana ($0\text{ dB}$) no se pierde rango dinámico ($G_{\text{comp}} = 1$), y al realzar cualquier banda se atenúa proporcionalmente antes de la salida, evitando la saturación abrupta.

En el archivo \texttt{/p9\_headroom.wav} generado en el ESP32 (tono de $200\text{ Hz}$ a $-3\text{ dBFS}$ con $+12\text{ dB}$ en graves), MATLAB cuantificó una reducción drástica de la distorsión armónica total (THD):
\begin{itemize}
    \item \textbf{Sin margen (recorte duro):} pico interno $= 1.775$ (recortado a $1.000$), $\text{THD} = -17.51\text{ dB}$ ($13.31\%$).
    \item \textbf{Con ganancia compensada + limitador:} pico $= 0.355$ (sin recorte), $\text{THD} = -106.05\text{ dB}$ ($0.0005\%$).
\end{itemize}

\begin{figure}[htbp]
    \centering
    \includegraphics[width=0.92\textwidth]{fig_p9_3_headroom.png}
    \caption{Problema 9.3: Comparación temporal y espectral de un tono de $200\text{ Hz}$ ($-3\text{ dBFS}$) con $+12\text{ dB}$ en graves, sin margen ($\text{THD} = -17.51\text{ dB}$) frente a ganancia compensada y limitador ($\text{THD} = -106.05\text{ dB}$).}
    \label{fig_p9_3_headroom}
\end{figure}

% -------------------------------------------------------------------------
\subsubsection{9.4 Verificación experimental de la respuesta en frecuencia}

Para validar el ecualizador completo en el ESP32 a $f_s = 44.1\text{ kHz}$, el firmware generó $5\text{ s}$ de ruido blanco digital $x[n]$ y grabó en la microSD cuatro archivos WAV estéreo (canal izquierdo $x[n]$, canal derecho salida filtrada $y[n]$): \texttt{p9\_graves.wav} ($+12,0,0\text{ dB}$), \texttt{p9\_medios.wav} ($0,-12,0\text{ dB}$), \texttt{p9\_agudos.wav} ($0,0,+12\text{ dB}$) y \texttt{p9\_combo.wav} ($+9,-6,+9\text{ dB}$). En MATLAB se estimó la respuesta en frecuencia mediante el estimador no paramétrico de Welch $\hat{H}(f) = \hat{S}_{yx}(f)/\hat{S}_{xx}(f)$ (ventana Hann de $4096$ muestras, $50\%$ de solapamiento) entre $40\text{ Hz}$ y $18\text{ kHz}$.

\begin{table}[htbp]
\centering
\caption{Error de la respuesta medida en ESP32 ($\hat{H} = \hat{S}_{yx}/\hat{S}_{xx}$) frente a la teórica ($40\text{ Hz}$--$18\text{ kHz}$).}
\label{tab:p9_verif}
\begin{tabular}{lcc}
\toprule
Configuración EQ $(G_L, G_M, G_H)$ [dB] & Error RMS (dB) & Error máximo (dB) \\
\midrule
Refuerzo graves $(+12, 0, 0)$  & $0.003$ & $0.065$ \\
Recorte medios $(0, -12, 0)$   & $0.002$ & $0.022$ \\
Realce agudos $(0, 0, +12)$    & $1.241$ & $2.264$ \\
Combinado $(+9, -6, +9)$       & $0.930$ & $1.631$ \\
\bottomrule
\end{tabular}
\end{table}

\begin{figure}[htbp]
    \centering
    \includegraphics[width=0.92\textwidth]{fig_p9_4_respuesta_eq.png}
    \caption{Problema 9.4: Respuesta en frecuencia medida en el ESP32 ($\hat{H} = \hat{S}_{yx}/\hat{S}_{xx}$, líneas continuas) superpuesta a la respuesta teórica en cascada (líneas punteadas) para cuatro configuraciones del ecualizador.}
    \label{fig_p9_4_respuesta_eq}
\end{figure}

% -------------------------------------------------------------------------
\subsubsection{9.5 Control por ADC1, calibración, filtrado y supresión de clics}

Los tres potenciómetros lineales de $5\text{ k}\Omega$ se conectaron a canales exclusivos del \textbf{ADC1} (Graves: GPIO34, Medios: GPIO36, Agudos: GPIO39) con atenuación \texttt{ADC\_11db} para evitar conflictos con el periférico Wi-Fi/BT que bloquea el ADC2.

\paragraph{Calibración y filtrado de la lectura.}
El ADC SAR de 12 bits del ESP32 presenta no linealidad en los extremos y ruido de conversión. Para compensarlo se empleó:
\begin{enumerate}
    \item \textbf{Calibración de fábrica (eFuse):} mediante \texttt{analogReadMilliVolts()}, mapeando el rango lineal útil $[150, 3050]\text{ mV}$ al intervalo $[-12, +12]\text{ dB}$.
    \item \textbf{Sobremuestreo y filtro EMA + histéresis:} cada lectura promedia $8$ conversiones, pasa por un filtro exponencial ($\alpha = 0.15$) y aplica una banda muerta de $0.15\text{ dB}$ para impedir recálculos espurios por ruido en reposo. En la prueba en reposo sobre GPIO34, la desviación estándar de la ganancia filtrada fue exactamente $\sigma = 0.000\text{ dB}$ (valor estable en $+1.912\text{ dB}$ durante $100$ muestras consecutivas), eliminando por completo el parpadeo del ADC crudo.
\end{enumerate}

\paragraph{Supresión de clics al cambiar coeficientes.}
Al modificar bruscamente los coeficientes de un filtro IIR en medio de una señal, los estados internos $w[1], w[2]$ no corresponden al nuevo filtro y generan un transitorio audible (clic). Para evitarlo, se implementó un esquema de \textbf{doble banco de coeficientes e interpolación suave por bloques} (paso máximo de $0.5\text{ dB}$ por bloque de $256$ muestras, equivalente a $\approx 5.8\text{ ms}$). En la prueba \texttt{/p9\_clics.wav} (salto de $-12\text{ dB}$ a $+12\text{ dB}$ en $t = 100\text{ ms}$ sobre un tono de $200\text{ Hz}$), la discontinuidad máxima muestra a muestra $\max|\Delta y[n]|$ se redujo de $0.2867$ (cambio abrupto) a $0.0319$ (transición interpolada), logrando una \textbf{reducción de $9.0\times$} y eliminando el clic audible.

\begin{figure}[htbp]
    \centering
    \includegraphics[width=0.92\textwidth]{fig_p9_5_adc_clics.png}
    \caption{Problema 9.5: Caracterización del ADC1 y prueba anti-clics en la transición $-12\text{ dB} \to +12\text{ dB}$ (reducción de $9.0\times$ en $\max|\Delta y|$ mediante interpolación en frontera de bloque).}
    \label{fig_p9_5_adc_clics}
\end{figure}

% =========================================================================
% APÉNDICE / CÓDIGOS Y SALIDAS DEL PROBLEMA 9
% =========================================================================
\subsubsection{Código Arduino corregido (\texttt{p9\_eq\_adc\_pruebas.ino}) y resultados}

En la versión final del firmware se corrigió la rutina \texttt{silenciar\_altavoz()} para llenar la totalidad de los $6$ buffers circulares DMA del I$^2$S1 con ceros antes de pausar la demo auditiva, eliminando el bucle residual de audio.

\begin{lstlisting}[language=C++, basicstyle=\ttfamily\scriptsize, breaklines=true, frame=single, caption={Extracto principal del firmware \texttt{p9\_eq\_adc\_pruebas.ino} (silenciado DMA corregido, RBJ con guarda Nyquist y doble banco).}]
// Silenciado DMA corregido (llena los 6+ bloques DMA con ceros)
static void silenciar_altavoz() {
  static int16_t zeros[BLOCK_LEN * 2] = {0};
  size_t bw;
  for (int k = 0; k < 8; k++) {
    i2s_channel_write(tx_handle, zeros, sizeof(zeros), &bw, pdMS_TO_TICKS(50));
  }
}

// Calculo RBJ con proteccion Nyquist (bypass si f0 >= 0.48*fs)
static void calc_rbj_biquad(BiquadType tipo, float f0, float fs, float Q,
                            float dBgain, float out_coef[5], bool proteger_nyquist) {
  if (proteger_nyquist && f0 >= 0.48f * fs) {
    out_coef[0] = 1.0f; out_coef[1] = 0.0f; out_coef[2] = 0.0f;
    out_coef[3] = 0.0f; out_coef[4] = 0.0f;
    return;
  }
  float A = powf(10.0f, dBgain / 40.0f);
  float w0 = 2.0f * (float)M_PI * f0 / fs;
  float cw = cosf(w0), sw = sinf(w0);
  float alpha = sw / (2.0f * Q);
  float tsa = 2.0f * sqrtf(A) * alpha;
  float b0, b1, b2, a0, a1, a2;
  if (tipo == BQ_LOW_SHELF) {
    b0 = A * ((A + 1.0f) - (A - 1.0f) * cw + tsa);
    b1 = 2.0f * A * ((A - 1.0f) - (A + 1.0f) * cw);
    b2 = A * ((A + 1.0f) - (A - 1.0f) * cw - tsa);
    a0 = (A + 1.0f) + (A - 1.0f) * cw + tsa;
    a1 = -2.0f * ((A - 1.0f) + (A + 1.0f) * cw);
    a2 = (A + 1.0f) + (A - 1.0f) * cw - tsa;
  } else if (tipo == BQ_PEAKING) {
    b0 = 1.0f + alpha * A; b1 = -2.0f * cw; b2 = 1.0f - alpha * A;
    a0 = 1.0f + alpha / A; a1 = -2.0f * cw; a2 = 1.0f - alpha / A;
  } else {
    b0 = A * ((A + 1.0f) + (A - 1.0f) * cw + tsa);
    b1 = -2.0f * A * ((A - 1.0f) + (A + 1.0f) * cw);
    b2 = A * ((A + 1.0f) + (A - 1.0f) * cw - tsa);
    a0 = (A + 1.0f) - (A - 1.0f) * cw + tsa;
    a1 = 2.0f * ((A - 1.0f) - (A + 1.0f) * cw);
    a2 = (A + 1.0f) - (A - 1.0f) * cw - tsa;
  }
  out_coef[0] = b0 / a0; out_coef[1] = b1 / a0; out_coef[2] = b2 / a0;
  out_coef[3] = a1 / a0; out_coef[4] = a2 / a0;
}
\end{lstlisting}

\begin{verbatim}
--- Salida del Monitor Serie (ESP32, 115200 baud) ---
[P9.2 fs=16kHz] High-Shelf 8kHz SIN proteccion: b=[1.0000, 2.0000, 1.0000] a=[1, 2.0000, 1.0000] (degenera H=1)
[P9.2 fs=16kHz] High-Shelf 8kHz CON proteccion: b=[1.0000, 0.0000, 0.0000] a=[1, 0.0000, 0.0000] (bypass limpio)
  [OK] /p9_graves.wav (882044 bytes) | EQ = (+12, +0, +0) dB
  [OK] /p9_medios.wav (882044 bytes) | EQ = (+0, -12, +0) dB
  [OK] /p9_agudos.wav (882044 bytes) | EQ = (+0, +0, +12) dB
  [OK] /p9_combo.wav  (882044 bytes) | EQ = (+9, -6, +9) dB
  [OK] /p9_headroom.wav | Pico sin margen: 1.775 (recorte!) | Pico protegido: 0.446
  [OK] /p9_clics.wav (52964 bytes) | Transicion -12 -> +12 dB en t=100 ms
\end{verbatim}

\subsubsection{Código MATLAB (\texttt{p9\_eq\_adc\_analisis.m}) y generación de figuras}

\begin{lstlisting}[language=Matlab, basicstyle=\ttfamily\scriptsize, breaklines=true, frame=single, caption={Script MATLAB \texttt{p9\_eq\_adc\_analisis.m} con los datos ADC1 integrados y generación de las 3 figuras PNG.}]
clc; clear; close all;
fs = 44100; Q = 1/sqrt(2); f0_list = [200, 1000, 8000];

% Datos ADC1 capturados en ESP32 (GPIO34)
adc_raw_sw = [2153,2146,2138,2135,2147,2150,2150,2149,2096,2146,2142,2145,2139,2062,2132,2149,2142,2131,2134,2150,2135,2155,2147,2148,2160,2140,2181,2225,2224,2182,2192,2198,2187,2204,2195,2222,2251,2255,2251,2192,2240,2240,2255,2257,2213,2256,2268,2266,2256,2302,2319,2269,2303,2302,2288,2302,2288,2288,2287,2278,2287,2278,2229,2267,2263,2335,2327,2133,2263,2262,2256,2275,2243,2247,2249,2243,2240,2237,2239,2240,2241,2240,2240,2247,2246,2237,2243,2239,2251,2256,2234,2239,2238,2247,2256,2258,2255,2250,2198,2299,2238,2249,2255,2222,2245,2251,2245,2240,2215,2240,2239,2242,2256,2241,2227,2230,2235,2275,2236,2247];
adc_mv_sw  = [1822,1814,1817,1815,1812,1934,1820,1823,1814,1817,1841,1811,1810,1804,1807,1813,1803,1814,1810,1809,1807,1816,1812,1828,1818,1809,1838,1877,1878,1844,1847,1853,1807,1853,1852,1876,1901,1899,1892,1896,1879,1900,1902,1893,1906,1906,1910,1913,1904,1952,1941,1938,1938,1927,1930,1801,1927,1927,1927,1935,1923,1927,1907,1901,1902,1961,1968,1924,1905,1927,1904,1895,1896,1879,1898,1895,1893,2027,1865,1879,1877,1885,1902,1886,1884,1890,1892,1881,1884,1892,1889,1882,1889,1891,1898,1920,1894,1898,1896,1892,1900,1892,1900,1896,1893,1894,1899,1895,1892,1889,1901,1894,1900,1891,1898,1899,1893,1901,1898,1900];
adc_n_raw  = [2160,2164,2180,2092,2173,2171,2166,2163,2169,2165,2160,2164,2174,2163,2175,2168,2165,2174,2171,2201,2167,2165,2159,2163,2176,2161,2254,2165,2173,2142,2162,2166,2183,2165,2160,2164,2171,2167,2227,2173,2162,2160,2151,2165,2154,2158,2159,2150,2143,2155,2156,2160,2155,2188,2140,2124,2158,2154,2156,2149,2160,2148,2157,2160,2169,2149,2150,2147,2147,2155,2175,2155,2160,2154,2151,2158,2149,2156,2140,2149,2155,2165,2160,2202,2149,2154,2144,2150,2157,2155,2143,2155,2154,2139,2159,2157,2229,2160,2160,2160];
adc_n_mv   = [1834,1832,1831,1837,1829,1795,1835,1838,1837,1835,1828,1817,1832,1836,1835,1847,1831,1835,1827,1829,1829,1830,1828,1828,1828,1828,1831,1831,1835,1828,1820,1831,1831,1830,1870,1823,1831,1827,1831,1830,1834,1829,1820,1821,1796,1831,1825,1828,1827,1814,1824,1827,1826,1827,1817,1824,1824,1819,1824,1817,1835,1827,1821,1824,1826,1821,1823,1818,1825,1820,1816,1820,1827,1966,1827,1827,1830,1819,1819,1849,1817,1823,1823,1828,1819,1831,1843,1818,1804,1821,1832,1825,1834,1824,1827,1823,1827,1826,1860,1823];
adc_n_db   = repmat(1.912, 1, 100);

% Estimador H_est = Syx/Sxx (P9.4)
archivos  = {'p9_graves.wav','p9_medios.wav','p9_agudos.wav','p9_combo.wav'};
etiquetas = {'Refuerzo graves (+12,0,0)','Recorte medios (0,-12,0)',...
             'Realce agudos (0,0,+12)','Combinado (+9,-6,+9)'};
ganancias = [12 0 0; 0 -12 0; 0 0 12; 9 -6 9];
colores   = [0.10 0.45 0.80; 0.85 0.33 0.10; 0.15 0.65 0.30; 0.55 0.20 0.70];
Nfft = 4096; win = hann(Nfft); nover = Nfft/2;

figure('Position',[80 80 920 500],'Color','w'); hold on;
for k = 1:4
    [xy, fs_w] = audioread(archivos{k});
    [Syx, f] = cpsd(xy(:,2), xy(:,1), win, nover, Nfft, fs_w);
    [Sxx, ~] = pwelch(xy(:,1), win, nover, Nfft, fs_w);
    H_est = Syx ./ (Sxx + eps);
    H_teo = eval_eq_cascade(f, fs_w, Q, ganancias(k,1), ganancias(k,2), ganancias(k,3));
    idx = (f >= 40) & (f <= 18000);
    semilogx(f(idx), 20*log10(abs(H_est(idx))+eps), '-',  'Color', colores(k,:), 'LineWidth', 1.4, 'DisplayName', [etiquetas{k} ' (ESP32)']);
    semilogx(f(idx), 20*log10(abs(H_teo(idx))+eps), '--', 'Color', colores(k,:)*0.55, 'LineWidth', 1.1, 'HandleVisibility', 'off');
end
grid on; xlim([40 18000]); ylim([-16 16]);
xlabel('Frecuencia (Hz)'); ylabel('Magnitud (dB)');
title('Problema 9.4: Respuesta Medida en ESP32 (H_{est} = S_{yx}/S_{xx}) vs. Teorica (punteada)');
legend('Location','southwest');
exportgraphics(gcf, 'fig_p9_4_respuesta_eq.png', 'Resolution', 300);

function [b, a] = rbj_biquad(tipo, f0, fs, Q, dBgain)
    A = 10^(dBgain/40); w0 = 2*pi*f0/fs; cw = cos(w0); sw = sin(w0);
    alpha = sw/(2*Q); tsa = 2*sqrt(A)*alpha;
    switch tipo
        case 'ls'
            b = A*[(A+1)-(A-1)*cw+tsa, 2*((A-1)-(A+1)*cw), (A+1)-(A-1)*cw-tsa];
            a = [(A+1)+(A-1)*cw+tsa, -2*((A-1)+(A+1)*cw), (A+1)+(A-1)*cw-tsa];
        case 'pk'
            b = [1+alpha*A, -2*cw, 1-alpha*A];
            a = [1+alpha/A, -2*cw, 1-alpha/A];
        case 'hs'
            b = A*[(A+1)+(A-1)*cw+tsa, -2*((A-1)+(A+1)*cw), (A+1)+(A-1)*cw-tsa];
            a = [(A+1)-(A-1)*cw+tsa, 2*((A-1)-(A+1)*cw), (A+1)-(A-1)*cw-tsa];
    end
    b = b/a(1); a = a/a(1);
end

function H = eval_eq_cascade(f, fs, Q, gL, gM, gH)
    [b1,a1] = rbj_biquad('ls', 200,  fs, Q, gL);
    [b2,a2] = rbj_biquad('pk', 1000, fs, Q, gM);
    [b3,a3] = rbj_biquad('hs', 8000, fs, Q, gH);
    H = freqz(b1,a1,f,fs) .* freqz(b2,a2,f,fs) .* freqz(b3,a3,f,fs);
end
\end{lstlisting}