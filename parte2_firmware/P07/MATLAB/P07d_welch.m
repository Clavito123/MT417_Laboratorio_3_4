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
