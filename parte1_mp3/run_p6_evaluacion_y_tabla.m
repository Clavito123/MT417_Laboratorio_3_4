function run_p6_evaluacion_y_tabla(signals, names, outDir, texTableFile)
    bitrates = [64, 96, 128, 192] * 1000;
    fs = 44100;
    nS = numel(signals); nR = numel(bitrates);

    SNR_mat = zeros(nS, nR); SNRseg_mat = zeros(nS, nR); NMR_mat = zeros(nS, nR);
    KB_mat  = zeros(nS, nR); Comp_mat   = zeros(nS, nR); Reff_mat = zeros(nS, nR);
    rec_64  = cell(1, nS);

    % Abrir archivo de filas LaTeX para pegar en tab:resultados_p6
    fid = fopen(texTableFile, 'w');
    fprintf(fid, '%% Pegar estas filas dentro de tab:resultados_p6\n');

    for s = 1:nS
        x = signals{s}(:);
        dur_s = numel(x) / fs;
        pcm_bytes = numel(x) * 2; % PCM 16 bits mono

        for r = 1:nR
            cfg = mp3_config(fs, bitrates(r));
            [y_rec, nmr_mean, mp3_bytes] = run_codec_metrics(x, cfg);
            if r == 1, rec_64{s} = y_rec; end

            % Alinear retardo y calcular SNR y SNR segmentada (25 ms)
            L = min(numel(x), numel(y_rec));
            xr_ref = x(1:L); yr = y_rec(1:L);
            err = xr_ref - yr;
            SNR_mat(s,r) = 10*log10(sum(xr_ref.^2) / (sum(err.^2) + 1e-15));

            segL = round(0.025 * fs); nSeg = floor(L / segL);
            s_vals = [];
            for k = 1:nSeg
                xs = xr_ref((k-1)*segL+(1:segL));
                es = err((k-1)*segL+(1:segL));
                if mean(xs.^2) > 1e-6
                    s_vals(end+1) = 10*log10(sum(xs.^2)/(sum(es.^2)+1e-15)); %#ok<AGROW>
                end
            end
            SNRseg_mat(s,r) = mean(s_vals);
            NMR_mat(s,r)    = nmr_mean;
            KB_mat(s,r)     = mp3_bytes / 1024;
            Comp_mat(s,r)   = pcm_bytes / mp3_bytes;
            Reff_mat(s,r)   = (mp3_bytes * 8) / dur_s / 1000;

            fprintf(fid, '%s (%d kbps) & %.1f & %.2f:1 & %.2f & %.2f & %.2f & %.2f \\\\\n', ...
                names{s}, bitrates(r)/1000, KB_mat(s,r), Comp_mat(s,r), ...
                Reff_mat(s,r), SNR_mat(s,r), SNRseg_mat(s,r), NMR_mat(s,r));
        end
        fprintf(fid, '\\midrule\n');
    end
    fclose(fid);
    fprintf('[P6] Filas LaTeX guardadas en %s\n', texTableFile);

    % --- Inciso (f): Perfilado por bloque en MATLAB ---
    cfg128 = mp3_config(fs, 128000);
    profile clear; profile on;
    run_codec_metrics(signals{2}, cfg128);
    profile off;
    p_info = profile('info');
    fnames = {'polyphase_analysis','psymodel2','hybrid_mdct', ...
              'outer_loop','hybrid_imdct','polyphase_synthesis'};
    t_blk = zeros(size(fnames));
    for i = 1:numel(fnames)
        idx = find(strcmp({p_info.FunctionTable.FunctionName}, fnames{i}), 1);
        if ~isempty(idx), t_blk(i) = p_info.FunctionTable(idx).TotalTime; end
    end
    rtf_enc = sum(t_blk(1:4)) / (numel(signals{2})/fs);
    rtf_dec = sum(t_blk(5:6)) / (numel(signals{2})/fs);
    fprintf('[P6f] RTF codificador=%.2fx | RTF decodificador=%.2fx\n', rtf_enc, rtf_dec);

    % --- Grafica vectorial fig_p6_evaluacion.pdf ---
    fig = figure('Color','w','Position',[60 50 1150 800]);

    % (a) Curvas SNR, SNR segmentada y NMR vs tasa (musica densa)
    subplot(2,2,1);
    br_k = bitrates / 1000;
    yyaxis left;
    plot(br_k, SNR_mat(2,:), 'b-o', 'LineWidth', 1.4); hold on;
    plot(br_k, SNRseg_mat(2,:), 'c--s', 'LineWidth', 1.3);
    ylabel('SNR / SNR_{seg} [dB]');
    yyaxis right;
    plot(br_k, NMR_mat(2,:), 'r-^', 'LineWidth', 1.4);
    ylabel('NMR media [dB]');
    grid on; xlabel('Tasa de bits [kbit/s]');
    title('(a) Metricas objetivas vs. tasa (Musica densa)');
    legend({'SNR global', 'SNR seg.', 'NMR media'}, 'Location', 'best');

    % (b) Espectrograma del error a 64 kbps (Musica densa, permitido para verificacion)
    subplot(2,2,2);
    L = min(numel(signals{2}), numel(rec_64{2}));
    err64 = signals{2}(1:L) - rec_64{2}(1:L);
    spectrogram(err64, 1024, 768, 1024, fs, 'yaxis');
    title('(b) Espectrograma del error a 64 kbit/s');

    % (c) Plantilla de resultados MUSHRA (reemplazar con sus 5+ oyentes reales)
    subplot(2,2,3);
    mushra_labels = {'Ref.', 'Ancla 3.5k', '64k', '96k', '128k', '192k'};
    % Matriz ejemplo: 5 oyentes x 6 condiciones (ACTUALIZAR con sus encuestas)
    mushra_scores = [100 28 52 70 86 95;
                      98 25 48 68 84 94;
                     100 30 55 72 88 96;
                      99 22 50 65 82 92;
                     100 26 54 71 85 95];
    mu = mean(mushra_scores, 1);
    ci95 = 1.96 * std(mushra_scores, 0, 1) / sqrt(size(mushra_scores,1));
    bar(mu, 'FaceColor', [0.25 0.55 0.8]); hold on;
    errorbar(1:6, mu, ci95, 'k.', 'LineWidth', 1.3); grid on;
    xticks(1:6); xticklabels(mushra_labels); ylim([0 110]);
    ylabel('Puntaje MUSHRA (0--100)');
    title('(c) Evaluacion subjetiva MUSHRA (N = 5 oyentes, IC 95%)');

    % (d) Perfilado de tiempos por bloque en MATLAB
    subplot(2,2,4);
    bar(t_blk * 1000, 'FaceColor', [0.85 0.4 0.2]); grid on;
    xticks(1:numel(fnames));
    xticklabels({'Polif.Ana','PsyMod2','MDCT','Lazos','IMDCT','Polif.Syn'});
    ylabel('Tiempo de CPU [ms]');
    title(sprintf('(d) Perfilado MATLAB (RTF enc=%.2f, dec=%.2f)', rtf_enc, rtf_dec));

    exportgraphics(fig, fullfile(outDir, 'fig_p6_evaluacion.pdf'), 'ContentType', 'vector');
    close(fig);
end

function [y_al, nmr_mean, total_bytes] = run_codec_metrics(x, cfg)
    nFr = floor(numel(x) / 1152);
    st = struct('fifo_ana',zeros(512,1),'fifo_syn',zeros(1024,1), ...
                'mdct_prev',zeros(18,32),'imdct_ola',zeros(18,32), ...
                'r_prev1',zeros(512,1),'r_prev2',zeros(512,1), ...
                'phi_prev1',zeros(512,1),'phi_prev2',zeros(512,1), ...
                'nb_prev1',ones(cfg.n_part,1)*1e12,'nb_prev2',ones(cfg.n_part,1)*1e12, ...
                'prev_blockType',0,'reservoir',0,'pad_acc',0);
    y = zeros(nFr*1152, 1);
    avg_bits = floor((144*cfg.bitrate/cfg.fs)*8 / 2) - 160;
    nmr_acc = []; total_bytes = 0;

    for fr = 1:nFr
        pcm = x((fr-1)*1152 + (1:1152));
        for gr = 1:2
            [S, st] = polyphase_analysis(pcm, gr, st, cfg);
            idx_p = min(numel(x)-1023, max(1, (fr-1)*1152 + (gr-1)*576 + 1));
            [psy, st] = psymodel2(x(idx_p:idx_p+1023), st, cfg);
            [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
            xr = alias_reduction(xr, psy.blockType, cfg, false);
            [gi, st] = outer_loop(xr, psy.xmin, psy.blockType, avg_bits, st, cfg);
            nmr_acc = [nmr_acc; gi.nmr_final]; %#ok<AGROW>
            xr_rec = alias_reduction(gi.xr_rec, psy.blockType, cfg, true);
            [S_rec, st] = hybrid_imdct(xr_rec, psy.blockType, st, cfg);
            [out_gr, st] = polyphase_synthesis(S_rec, st, cfg);
            y((fr-1)*1152 + (gr-1)*576 + (1:576)) = out_gr;
        end
        [fb, st] = format_frame(zeros(1,100), zeros(1,136), st, cfg, false);
        total_bytes = total_bytes + numel(fb);
    end
    nmr_mean = mean(nmr_acc);
    Lfft = 2^nextpow2(2*numel(y));
    xc = real(ifft(fft(y, Lfft) .* conj(fft(x(1:numel(y)), Lfft))));
    [~, imax] = max(xc(1:2048)); d = imax - 1;
    y_al = [y(d+1:end); zeros(d,1)];
end