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
