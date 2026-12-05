function [psy, st] = psymodel2(pcm_win1024, st, cfg)
% PSYMODEL2 Modelo Psicoacustico II (ISO/IEC 11172-3) para un granulo
    N = 1024;
    w_hann = 0.5 - 0.5*cos(2*pi*(0:N-1)'/N);     % Hann sin Toolbox
    X = fft(pcm_win1024(:) .* w_hann, N);
    X = X(1:512);
    r = abs(X); phi = angle(X);

    % Prediccion lineal de magnitud y fase con 2 bloques previos
    r_hat   = 2*st.r_prev1 - st.r_prev2;
    phi_hat = 2*st.phi_prev1 - st.phi_prev2;
    num = sqrt((r.*cos(phi) - r_hat.*cos(phi_hat)).^2 + ...
               (r.*sin(phi) - r_hat.*sin(phi_hat)).^2);
    c = num ./ (r + abs(r_hat) + 1e-12);

    % Regla Layer III: lineas superiores (> 8.9 kHz, k >= 207) fijan c = 0.4
    c(208:512) = 0.4;

    st.r_prev2 = st.r_prev1; st.r_prev1 = r;
    st.phi_prev2 = st.phi_prev1; st.phi_prev1 = phi;

    % Energia y ponderacion por particion (~1/3 Bark)
    e_k = r.^2;
    e_b = accumarray(cfg.part_idx, e_k, [cfg.n_part 1], @sum);
    c_b = accumarray(cfg.part_idx, e_k .* c, [cfg.n_part 1], @sum);

    % Convolucion con funcion de dispersion
    ec_b = cfg.spread_mat.' * e_b;
    ct_b = cfg.spread_mat.' * c_b;

    % Indice de tonalidad tb in [0,1] y SNR exigida (Hellman: 29 dB / 6 dB)
    ratio_c = max(ct_b ./ (ec_b + 1e-15), 1e-12);
    t_b = min(1, max(0, -0.299 - 0.43*log(ratio_c)));
    minval_b = 6 * ones(cfg.n_part, 1);
    SNR_b = max(minval_b, 29*t_b + 6*(1 - t_b));

    % Umbral renormalizado + memoria temporal (2 granulos) + piso absoluto Tq
    nb_raw = (ec_b ./ (cfg.spread_norm + 1e-15)) .* 10.^(-SNR_b/10);
    nb_b = min(nb_raw, min(2*st.nb_prev1, 16*st.nb_prev2));
    st.nb_prev2 = st.nb_prev1; st.nb_prev1 = nb_raw;

    % Calibracion de Tq a escala de energia FFT (96 dB SPL = plena escala)
    qthr_b = 10.^((cfg.Tq_part - 96)/10) .* cfg.n_b * (N^2 / 4);
    thr_b  = max(nb_b, qthr_b);

    % Entropia perceptual PE (Ec. 5, cada termino <= 0)
    pe_terms = min(0, log((thr_b + 1) ./ (e_b + 1)));
    PE = -sum(cfg.n_b .* pe_terms);

    % Transferencia aproximada a las 21 bandas SFB largas (SMR y xmin)
    xmin = zeros(21, 1); SMR = zeros(21, 1);
    f_mdct = ((0:575)' + 0.5) * (cfg.fs / 1152);
    for s = 1:21
        f_lo = f_mdct(cfg.sfb_l(s) + 1);
        f_hi = f_mdct(cfg.sfb_l(s+1));
        mask_p = (cfg.f_part >= f_lo) & (cfg.f_part <= f_hi);
        if ~any(mask_p), [~, mask_p] = min(abs(cfg.f_part - (f_lo+f_hi)/2)); end
        xmin(s) = min(thr_b(mask_p)) * (cfg.sfb_l(s+1) - cfg.sfb_l(s));
        E_sfb   = sum(e_b(mask_p));
        SMR(s)  = 10*log10((E_sfb + 1e-15) / (xmin(s) + 1e-15));
    end

    % Maquina de estados (0:LONG, 1:START, 2:SHORT, 3:STOP)
    attack = (PE > 1800);
    switch st.prev_blockType
        case 0, blk = double(attack);
        case 1, blk = 2;
        case 2, blk = 2 + double(~attack);
        case 3, blk = double(attack);
    end
    st.prev_blockType = blk;

    psy = struct('e_b', e_b, 'thr_b', thr_b, 'qthr_b', qthr_b, ...
                 't_b', t_b, 'PE', PE, 'xmin', xmin, 'SMR', SMR, 'blockType', blk);
end