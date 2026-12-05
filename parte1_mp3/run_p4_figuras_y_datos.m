function run_p4_figuras_y_datos(x_musica, x_trans, outDir)
    cfg = mp3_config(44100, 128000);

    % --- Inciso (a): Verificacion Laplaciana del sesgo -0.0946 ---
    rng(42); N = 2e5; u = rand(N,1) - 0.5;
    x_lap = -0.8 * sign(u) .* log(1 - 2*abs(u));
    Delta = 0.25;
    q0 = round((abs(x_lap)/Delta).^(3/4));
    q1 = max(0, round((abs(x_lap)/Delta).^(3/4) - 0.0946));
    mse0 = mean((abs(x_lap) - Delta*q0.^(4/3)).^2);
    mse1 = mean((abs(x_lap) - Delta*q1.^(4/3)).^2);
    fprintf('[P4a] Mejora MSE Laplaciana con -0.0946: %.2f %%\n', 100*(mse0-mse1)/mse0);

    % --- Inciso (c), (e) y (f): NMR antes/despues, scfsi y reserva vs PE ---
    nFr = min(80, floor(numel(x_trans)/1152));
    st = struct('fifo_ana',zeros(512,1),'mdct_prev',zeros(18,32), ...
                'r_prev1',zeros(512,1),'r_prev2',zeros(512,1), ...
                'phi_prev1',zeros(512,1),'phi_prev2',zeros(512,1), ...
                'nb_prev1',ones(cfg.n_part,1)*1e12,'nb_prev2',ones(cfg.n_part,1)*1e12, ...
                'prev_blockType',0,'reservoir',0);
    avg_bits = floor((144*cfg.bitrate/cfg.fs)*8 / 2) - 160;
    PE_fr = zeros(nFr,1); res_fr = zeros(nFr,1);
    nmr_before = []; nmr_after = [];
    scfsi_saved = 0;

    for fr = 1:nFr
        pcm = x_trans((fr-1)*1152 + (1:1152));
        sf_gr = zeros(21, 2);
        for gr = 1:2
            [S, st] = polyphase_analysis(pcm, gr, st, cfg);
            idx_p = min(numel(x_trans)-1023, (fr-1)*1152 + (gr-1)*576 + 1);
            [psy, st] = psymodel2(x_trans(idx_p:idx_p+1023), st, cfg);
            [xr, st] = hybrid_mdct(S, psy.blockType, st, cfg);
            xr = alias_reduction(xr, psy.blockType, cfg, false);
            [gi, st] = outer_loop(xr, psy.xmin, psy.blockType, avg_bits, st, cfg);
            sf_gr(:, gr) = gi.sf;
            if fr == round(nFr/2) && gr == 1
                nmr_before = gi.nmr_init; nmr_after = gi.nmr_final;
            end
            PE_fr(fr) = max(PE_fr(fr), psy.PE);
        end
        res_fr(fr) = st.reservoir / 8; % en bytes
        % Cuantificar ahorro de scfsi (4 grupos de bandas en bloques largos)
        for g = 1:4
            bnds = cfg.scfsi_bands{g};
            if isequal(sf_gr(bnds,1), sf_gr(bnds,2))
                scfsi_saved = scfsi_saved + numel(bnds)*3; % ~3 bits/sf promedio
            end
        end
    end
    fprintf('[P4e] Ahorro estimado por scfsi: %d bits (%.1f bits/trama)\n', ...
            scfsi_saved, scfsi_saved/nFr);

    % --- Grafica vectorial fig_p4_nmr_reserva.pdf ---
    fig = figure('Color','w','Position',[100 100 960 560]);
    subplot(2,1,1);
    plot(0:20, nmr_before, 'r--o', 'LineWidth', 1.2); hold on;
    plot(0:20, nmr_after,  'b-s',  'LineWidth', 1.4);
    yline(0, 'k--', 'Umbral perceptual (0 dB)'); grid on;
    xlabel('Banda de factores de escala (SFB)'); ylabel('NMR [dB]');
    title('(a) Relacion ruido a mascara (NMR) antes y despues del lazo externo');
    legend({'Antes del lazo externo', 'Despues del lazo externo'}, 'Location', 'best');

    subplot(2,1,2);
    yyaxis left;  plot(1:nFr, res_fr, 'b-', 'LineWidth', 1.4); ylabel('Reserva [bytes]');
    yyaxis right; plot(1:nFr, PE_fr,  'r--', 'LineWidth', 1.1); ylabel('Entropia perceptual PE');
    grid on; xlabel('Numero de trama');
    title('(b) Ocupacion de la reserva de bits vs. entropia perceptual (PE)');
    legend({'Reserva [bytes]', 'PE maxima por trama'}, 'Location', 'best');

    exportgraphics(fig, fullfile(outDir, 'fig_p4_nmr_reserva.pdf'), 'ContentType', 'vector');
    close(fig);
end