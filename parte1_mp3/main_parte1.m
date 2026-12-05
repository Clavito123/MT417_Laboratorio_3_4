% MAIN_PARTE1 Regenera todas las figuras PDF vectoriales y tablas LaTeX de la Parte I
clear; clc; close all;

% Rutas independientes de la carpeta actual (requisito Seccion 2)
scriptDir = fileparts(mfilename('fullpath'));
addpath(scriptDir);
datosDir  = fullfile(scriptDir, '..', 'datos');
figDir    = fullfile(scriptDir, '..', 'datos', 'parte1_resultados', 'regenerados');
if ~exist(datosDir, 'dir'), mkdir(datosDir); end
if ~exist(figDir, 'dir'),   mkdir(figDir);   end

% Cargar las 3 senales .wav de /datos (o generar respaldo sintetico a 44.1 kHz)
fs = 44100;
wavFiles = {'tono_puro.wav', 'musica_densa.wav', 'transitorios.wav'};
names    = {'Tono puro', 'Musica densa', 'Transitorios'};
signals  = cell(1, 3);

for k = 1:3
    fpath = fullfile(datosDir, wavFiles{k});
    if exist(fpath, 'file')
        [x, fs_in] = audioread(fpath);
        assert(fs_in == fs, 'Todas las senales deben estar a 44.1 kHz.');
        signals{k} = x(:, 1);
    else
        t = (0 : 3*fs - 1)' / fs; % 3 segundos a 44.1 kHz
        rng(k);
        if k == 1
            x = 0.7*sin(2*pi*1000*t) + 1e-3*randn(size(t));
        elseif k == 2
            freqs = [220 330 440 660 880 1320 2640 5280 8800];
            x = sum(sin(2*pi*t*freqs), 2) / numel(freqs) + 0.08*randn(size(t));
            x = 0.8 * x / max(abs(x));
        else
            x = 1e-4*randn(size(t));
            for hit = [0.6 1.4 2.2]
                idx0 = round(hit * fs);
                tau = (0 : round(0.08*fs)-1)' / fs;
                burst = exp(-tau/0.008) .* (0.6*randn(size(tau)) + 0.4*sin(2*pi*2500*tau));
                x(idx0 : idx0+numel(tau)-1) = x(idx0 : idx0+numel(tau)-1) + 0.9*burst;
            end
        end
        audiowrite(fpath, x, fs, 'BitsPerSample', 16);
        signals{k} = x;
    end
end

fprintf('=== Ejecutando Parte I (MT417) ===\n');
run_p1_figuras_y_datos(figDir);
run_p2_figuras_y_datos(signals, names, figDir);
run_p3_figuras_y_datos(signals{3}, figDir);
run_p4_figuras_y_datos(signals{2}, signals{3}, figDir);
run_p6_evaluacion_y_tabla(signals, names, figDir, fullfile(figDir, 'tabla_p6.tex'));
fprintf('=== Listo: figuras PDF y tabla_p6.tex en %s ===\n', figDir);