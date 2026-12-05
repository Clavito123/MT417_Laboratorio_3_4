function res_p1 = run_p1_figuras_y_datos(outDir)
    cfg = mp3_config(44100, 128000);
    fs = cfg.fs;

    % --- Inciso (c): Respuesta en frecuencia de h[n] y las 32 subbandas ---
    nfft = 8192;
    [H0, f] = freqz(cfg.h_proto, 1, nfft, fs);   % Permitido para verificacion
    H0_db = 20*log10(abs(H0)/max(abs(H0)) + 1e-12);
    stop_att = max(H0_db(f > 850));

    H_all = zeros(nfft, 32);
    n = (0:511)';
    for m = 0:31
        hm = cfg.h_proto .* cos((2*m + 1)*(n - 16)*pi/64);
        Hm = freqz(hm, 1, nfft, fs);
        H_all(:, m+1) = 20*log10(abs(Hm)/max(abs(H0)) + 1e-12);
    end

    % --- Inciso (d): Tonos de 1 kHz, 5 kHz, 10.5 kHz y suma ---
    Nsig = 1152 * 6;
    t = (0:Nsig-1)' / fs;
    tonos = {sin(2*pi*1000*t), sin(2*pi*5000*t), sin(2*pi*10500*t), ...
             (sin(2*pi*1000*t)+sin(2*pi*5000*t)+sin(2*pi*10500*t))/3};
    E_sb = zeros(32, 4);
    for idx = 1:4
        st.fifo_ana = zeros(512,1);
        S_acc = [];
        for fr = 1:6
            pcm = tonos{idx}((fr-1)*1152 + (1:1152));
            for gr = 1:2
                [S, st] = polyphase_analysis(pcm, gr, st, cfg);
                S_acc = [S_acc; S]; %#ok<AGROW>
            end
        end
        E_sb(:, idx) = 10*log10(mean(S_acc(20:end,:).^2, 1) + 1e-15).';
    end

    % --- Inciso (e): Reconstruccion analisis-sintesis, retardo y SNR ---
    x_test = tonos{4};
    st.fifo_ana = zeros(512,1); st.fifo_syn = zeros(1024,1);
    y_rec = zeros(size(x_test));
    for fr = 1:6
        pcm = x_test((fr-1)*1152 + (1:1152));
        for gr = 1:2
            [S, st] = polyphase_analysis(pcm, gr, st, cfg);
            [out_gr, st] = polyphase_synthesis(S, st, cfg);
            y_rec((fr-1)*1152 + (gr-1)*576 + (1:576)) = out_gr;
        end
    end
    % Correlacion cruzada via FFT (sin Toolbox)
    Lfft = 2^nextpow2(2*Nsig);
    xc = real(ifft(fft(y_rec, Lfft) .* conj(fft(x_test, Lfft))));
    [~, imax] = max(xc(1:1024));
    delay_meas = imax - 1;
    x_al = x_test(1001 : end - delay_meas);
    y_al = y_rec(1001 + delay_meas : end);
    snr_rec = 10*log10(sum(x_al.^2) / sum((x_al - y_al).^2));

    res_p1 = struct('stop_att_dB', stop_att, 'delay_samples', delay_meas, ...
                    'snr_rec_dB', snr_rec, 'E_sb_dB', E_sb);
    fprintf('[P1] Rechazo=%.2f dB | Retardo=%d muestras | SNR rec=%.2f dB\n', ...
            stop_att, delay_meas, snr_rec);

    % --- Grafica vectorial fig_p1_subbandas.pdf ---
    fig = figure('Color','w','Position',[100 100 950 560]);
    subplot(2,1,1);
    semilogx(f(2:end), H_all(2:end,:), 'LineWidth', 0.7); hold on;
    semilogx(f(2:end), H0_db(2:end), 'k', 'LineWidth', 1.6); grid on;
    xlim([20 22050]); ylim([-110 5]);
    xlabel('Frecuencia f [Hz]'); ylabel('Magnitud [dB]');
    title('Respuesta en magnitud del prototipo h[n] (negro) y 32 subbandas');
    legend({'Subbandas 0..31', 'Prototipo h[n]'}, 'Location', 'southwest');

    subplot(2,1,2);
    stem(0:31, E_sb(:,4), 'filled', 'LineWidth', 1.2); grid on;
    xlim([-0.5 31.5]); ylim([-110 0]);
    xlabel('Indice de subbanda m'); ylabel('Energia media [dB]');
    title('Energia por subbanda para suma de tonos (1 kHz, 5 kHz y 10.5 kHz)');
    exportgraphics(fig, fullfile(outDir, 'fig_p1_subbandas.pdf'), 'ContentType', 'vector');
    close(fig);
end