function res_p3 = run_p3_figuras_y_datos(x_trans, outDir)
    cfg = mp3_config(44100, 64000);
    fs = cfg.fs;

    % --- Inciso (b): Verificacion numerica de la condicion TDAC (Ec. 8) ---
    wL = cfg.win_mdct(:,1); wSt = cfg.win_mdct(:,2); wSp = cfg.win_mdct(:,4);
    n = 1:18;
    err_LL   = max(abs(wL(18+n).^2 + wL(n).^2 - 1));
    err_LSt  = max(abs(wL(18+n).^2 + wSt(n).^2 - 1));
    err_SpL  = max(abs(wSp(18+n).^2 + wL(n).^2 - 1));
    fprintf('[P3] Errores TDAC: L->L=%.1e | L->START=%.1e | STOP->L=%.1e\n', ...
            err_LL, err_LSt, err_SpL);

    % --- Inciso (d): Barrido tonal sobre la frontera s=1 (689.06 Hz) ---
    f_sweep = linspace(500, 900, 81);
    e_alias_sin = zeros(size(f_sweep));
    e_alias_con = zeros(size(f_sweep));
    t = (0:1152*3-1)' / fs;
    for k = 1:numel(f_sweep)
        xt = sin(2*pi*f_sweep(k)*t);
        st.fifo_ana = zeros(512,1); st.mdct_prev = zeros(18,32);
        for fr = 1:3
            for gr = 1:2
                [S, st] = polyphase_analysis(xt((fr-1)*1152+(1:1152)), gr, st, cfg);
                [xr, st] = hybrid_mdct(S, 0, st, cfg);
            end
        end
        xr_red = alias_reduction(xr, 0, cfg, false);
        % Energia de fuga en la subbanda opuesta (sb 1 vs sb 2)
        if f_sweep(k) < 689.0625
            e_alias_sin(k) = 10*log10(sum(xr(19:36).^2) / (sum(xr(1:18).^2) + 1e-12) + 1e-12);
            e_alias_con(k) = 10*log10(sum(xr_red(19:36).^2) / (sum(xr_red(1:18).^2) + 1e-12) + 1e-12);
        else
            e_alias_sin(k) = 10*log10(sum(xr(1:18).^2) / (sum(xr(19:36).^2) + 1e-12) + 1e-12);
            e_alias_con(k) = 10*log10(sum(xr_red(1:18).^2) / (sum(xr_red(19:36).^2) + 1e-12) + 1e-12);
        end
    end

    % --- Inciso (f): Pre-eco a 64 kbps (solo bloques largos vs adaptativo) ---
    y_long  = encode_decode_mode(x_trans, cfg, true);
    y_adapt = encode_decode_mode(x_trans, cfg, false);
    [~, n0] = max(abs(x_trans));                       % Posicion del ataque
    n_pre   = max(1, n0 - round(0.010*fs)) : (n0 - 1); % 10 ms previos
    E_long  = sum((x_trans(n_pre) - y_long(n_pre)).^2);
    E_adapt = sum((x_trans(n_pre) - y_adapt(n_pre)).^2);
    delta_pre_dB = 10*log10((E_long + 1e-15) / (E_adapt + 1e-15));
    fprintf('[P3] Reduccion de pre-eco (10 ms previos a 64 kbps): %.2f dB\n', delta_pre_dB);
    res_p3 = struct('delta_pre_dB', delta_pre_dB, 'err_TDAC', max([err_LL err_LSt err_SpL]));

    % --- Grafica vectorial fig_p3_mdct_alias.pdf ---
    fig = figure('Color','w','Position',[100 100 960 560]);
    subplot(2,1,1);
    plot(f_sweep, e_alias_sin, 'r--', 'LineWidth', 1.3); hold on;
    plot(f_sweep, e_alias_con, 'b-',  'LineWidth', 1.4);
    xline(689.0625, 'k:', 'Frontera 689.1 Hz'); grid on;
    xlabel('Frecuencia del tono [Hz]'); ylabel('Relacion alias / banda principal [dB]');
    title('(a) Efecto de las mariposas de reduccion de alias en la frontera s=1');
    legend({'Sin mariposas', 'Con mariposas'}, 'Location', 'south');

    subplot(2,1,2);
    win_plot = max(1, n0 - round(0.015*fs)) : min(numel(x_trans), n0 + round(0.015*fs));
    t_ms = (win_plot - n0) / fs * 1000;
    plot(t_ms, x_trans(win_plot) - y_long(win_plot),  'r-', 'LineWidth', 1.0); hold on;
    plot(t_ms, x_trans(win_plot) - y_adapt(win_plot), 'b-', 'LineWidth', 1.2);
    xline(-10, 'k--'); xline(0, 'k--', 'Ataque'); grid on;
    xlabel('Tiempo relativo al ataque [ms]'); ylabel('Error x[n] - x_{rec}[n]');
    title(sprintf('(b) Error de pre-eco a 64 kbps (mejora = %.2f dB en [-10, 0] ms)', delta_pre_dB));
    legend({'Solo bloques largos', 'Conmutacion adaptativa'}, 'Location', 'northwest');
    exportgraphics(fig, fullfile(outDir, 'fig_p3_mdct_alias.pdf'), 'ContentType', 'vector');
    close(fig);
end

function y_al = encode_decode_mode(x, cfg, force_long)
% Simulacion completa del lazo de cuantificacion a 64 kbps para medir pre-eco
    nFr = floor(numel(x) / 1152);
    st.fifo_ana = zeros(512,1); st.fifo_syn = zeros(1024,1);
    st.mdct_prev = zeros(18,32); st.imdct_ola = zeros(18,32);
    st.r_prev1 = zeros(512,1); st.r_prev2 = zeros(512,1);
    st.phi_prev1 = zeros(512,1); st.phi_prev2 = zeros(512,1);
    st.nb_prev1 = ones(cfg.n_part,1)*1e12; st.nb_prev2 = ones(cfg.n_part,1)*1e12;
    st.prev_blockType = 0; st.reservoir = 0;
    y = zeros(nFr*1152, 1);
    bits_gr = floor((144*cfg.bitrate/cfg.fs)*8 / 2) - 160;
    for fr = 1:nFr
        pcm = x((fr-1)*1152 + (1:1152));
        for gr = 1:2
            [S, st] = polyphase_analysis(pcm, gr, st, cfg);
            idx_p = min(numel(x)-1023, max(1, (fr-1)*1152 + (gr-1)*576 + 1));
            [psy, st] = psymodel2(x(idx_p : idx_p+1023), st, cfg);
            blk = double(~force_long) * psy.blockType;
            [xr, st] = hybrid_mdct(S, blk, st, cfg);
            xr = alias_reduction(xr, blk, cfg, false);
            [gi, st] = outer_loop(xr, psy.xmin, blk, bits_gr, st, cfg);
            xr_rec = alias_reduction(gi.xr_rec, blk, cfg, true);
            [S_rec, st] = hybrid_imdct(xr_rec, blk, st, cfg);
            [out_gr, st] = polyphase_synthesis(S_rec, st, cfg);
            y((fr-1)*1152 + (gr-1)*576 + (1:576)) = out_gr;
        end
    end
    % Alineacion exacta de retardo por correlacion FFT
    Lfft = 2^nextpow2(2*numel(y));
    xc = real(ifft(fft(y, Lfft) .* conj(fft(x(1:numel(y)), Lfft))));
    [~, imax] = max(xc(1:2048)); d = imax - 1;
    y_al = [y(d+1:end); zeros(d,1)];
end