function run_p2_figuras_y_datos(signals, names, outDir)
    cfg = mp3_config(44100, 128000);
    f_log = logspace(log10(20), log10(20000), 1000);
    z_f = 13*atan(0.00076*f_log) + 3.5*atan((f_log/7500).^2);
    Tq_f = 3.64*(f_log/1000).^(-0.8) - 6.5*exp(-0.6*(f_log/1000 - 3.3).^2) ...
         + 1e-3*(f_log/1000).^4;

    fig = figure('Color','w','Position',[80 60 1100 780]);

    % 1) Bark y Tq(f)
    subplot(2,2,1);
    yyaxis left;  semilogx(f_log, z_f, 'b-', 'LineWidth', 1.4); ylabel('Tasa critica z(f) [Bark]');
    yyaxis right; semilogx(f_log, Tq_f, 'r--', 'LineWidth', 1.4); ylabel('Umbral absoluto T_q(f) [dB SPL]');
    grid on; xlim([20 20000]); xlabel('Frecuencia f [Hz]');
    title('(a) Escala de bandas criticas y umbral absoluto');
    legend({'z(f) [Bark]', 'T_q(f) [dB SPL]'}, 'Location', 'northwest');

    % Ejecutar psymodel2 en las 3 senales
    psy_mid = cell(1,3); PE_all = cell(1,3); blk_all = cell(1,3);
    for s = 1:3
        x = signals{s};
        nGr = floor((numel(x) - 1024) / 576);
        st = struct('r_prev1',zeros(512,1),'r_prev2',zeros(512,1), ...
                    'phi_prev1',zeros(512,1),'phi_prev2',zeros(512,1), ...
                    'nb_prev1',ones(cfg.n_part,1)*1e12,'nb_prev2',ones(cfg.n_part,1)*1e12, ...
                    'prev_blockType',0);
        PE_vec = zeros(nGr,1); blk_vec = zeros(nGr,1);
        for g = 1:nGr
            seg = x((g-1)*576 + (1:1024));
            [psy, st] = psymodel2(seg, st, cfg);
            PE_vec(g) = psy.PE; blk_vec(g) = psy.blockType;
            if g == round(nGr/2), psy_mid{s} = psy; end
        end
        PE_all{s} = PE_vec; blk_all{s} = blk_vec;
    end

    % 2) Espectro, umbral y Tq (senal musical densa, granulo central)
    subplot(2,2,2);
    p = psy_mid{2};
    semilogx(cfg.f_part(2:end), 10*log10(p.e_b(2:end)+1e-12), 'b', 'LineWidth', 1.2); hold on;
    semilogx(cfg.f_part(2:end), 10*log10(p.thr_b(2:end)+1e-12), 'r-', 'LineWidth', 1.4);
    semilogx(cfg.f_part(2:end), 10*log10(p.qthr_b(2:end)+1e-12), 'k--', 'LineWidth', 1.0);
    grid on; xlim([40 20000]); xlabel('Frecuencia f [Hz]'); ylabel('Nivel [dB rel.]');
    title(['(b) Espectro, umbral y T_q (' names{2} ')']);
    legend({'Espectro e_b', 'Umbral thr_b', 'Umbral T_q'}, 'Location', 'southwest');

    % 3) Indice de tonalidad por particion (tono puro vs transitorios)
    subplot(2,2,3);
    stem(1:cfg.n_part, psy_mid{1}.t_b, 'b', 'filled', 'MarkerSize', 3); hold on;
    stem(1:cfg.n_part, psy_mid{3}.t_b, 'r', 'MarkerSize', 3); grid on;
    xlabel('Indice de particion b'); ylabel('Indice de tonalidad t_b');
    ylim([-0.05 1.1]); title('(c) Tonalidad: tono puro vs. transitorios');
    legend({names{1}, names{3}}, 'Location', 'northeast');

    % 4) Evolucion temporal de PE y tipos de bloque (senal con transitorios)
    subplot(2,2,4);
    t_gr = (0:numel(PE_all{3})-1) * (576 / cfg.fs);
    yyaxis left; plot(t_gr, PE_all{3}, 'b-', 'LineWidth', 1.1); hold on;
    yline(1800, 'k--', 'PE = 1800'); ylabel('Entropia perceptual PE');
    yyaxis right; stairs(t_gr, blk_all{3}, 'r-', 'LineWidth', 1.2);
    ylim([-0.3 3.5]); yticks(0:3); yticklabels({'LONG','START','SHORT','STOP'});
    ylabel('Tipo de bloque'); xlabel('Tiempo [s]'); grid on;
    title(['(d) Evolucion de PE y conmutacion (' names{3} ')']);

    exportgraphics(fig, fullfile(outDir, 'fig_p2_psicoacustica.pdf'), 'ContentType', 'vector');
    close(fig);
end