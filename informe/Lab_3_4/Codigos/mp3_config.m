function cfg = mp3_config(fs, bitrate)
% MP3_CONFIG Carga y valida tablas normativas ISO/IEC 11172-3 (mono, 44.1 kHz)
    if nargin < 1, fs = 44100; end
    if nargin < 2, bitrate = 128000; end
    cfg.fs = fs;
    cfg.bitrate = bitrate;
    cfg.delay = 528;

    % --- 1) Ventana C[0..511] del banco polifasico (Tabla B.3 ISO/IEC 11172-3) ---
    rootDir = fileparts(mfilename('fullpath'));
    cFile = fullfile(rootDir, '..', 'datos', 'C_iso11172.txt');
    if exist(cFile, 'file')
        cfg.C = load(cFile);
        cfg.C = cfg.C(:);
        assert(numel(cfg.C) == 512, 'C_iso11172.txt debe tener 512 coeficientes.');
    else
        warning(['No se encontro C_iso11172.txt en /datos. Usando prototipo ' ...
                 'sinc-Blackman de respaldo SOLO para pruebas preliminares.']);
        n = (0:511)' - 255.5;
        h_tmp = (sin(pi*n/32) ./ (pi*n)) .* (0.42 - 0.5*cos(2*pi*(0:511)'/511) ...
                + 0.08*cos(4*pi*(0:511)'/511));
        h_tmp = h_tmp / sum(h_tmp) * 32;
        cfg.C = h_tmp .* ((-1).^floor((0:511)'/64));
    end
    cfg.h_proto = cfg.C .* ((-1).^floor((0:511)'/64));

    % Matrices de analisis M (32x64) y sintesis N (64x32)
    m = (0:31)'; k = 0:63;
    cfg.M = cos((2*m + 1) .* (k - 16) * pi / 64);
    i_syn = (0:63)'; k_syn = 0:31;
    cfg.N_syn = cos((16 + i_syn) .* (2*k_syn + 1) * pi / 64);

    % --- 2) Cuatro ventanas normativas MDCT (N=18 largo, N=6 corto) ---
    n36 = (0:35)'; n12 = (0:11)';
    w_long = sin(pi/36 * (n36 + 0.5));
    w_start = zeros(36,1);
    w_start(1:18)  = sin(pi/36 * ((0:17)' + 0.5));
    w_start(19:24) = 1;
    w_start(25:30) = sin(pi/12 * ((6:11)' + 0.5));
    w_stop = flipud(w_start);
    cfg.win_mdct  = [w_long, w_start, zeros(36,1), w_stop]; % columnas 1,2,4
    cfg.win_short = sin(pi/12 * (n12 + 0.5));

    % Matrices MDCT e IMDCT (N=18 y N=6)
    k18 = (0:17)'; n36r = 0:35;
    cfg.C_mdct18  = cos(pi/(4*18) * (2*n36r + 1 + 18) .* (2*k18 + 1));
    cfg.C_imdct18 = (2/18) * cfg.C_mdct18.';
    k6 = (0:5)'; n12r = 0:11;
    cfg.C_mdct6   = cos(pi/(4*6) * (2*n12r + 1 + 6) .* (2*k6 + 1));
    cfg.C_imdct6  = (2/6) * cfg.C_mdct6.';

    % --- 3) Constantes de mariposas de reduccion de alias (ISO/IEC 11172-3) ---
    cfg.ci = [-0.6, -0.535, -0.33, -0.185, -0.095, -0.041, -0.0142, -0.0037];
    cfg.cs = 1 ./ sqrt(1 + cfg.ci.^2);
    cfg.ca = cfg.ci ./ sqrt(1 + cfg.ci.^2);

    % --- 4) Bandas de factores de escala SFB exactas para fs = 44.1 kHz ---
    cfg.sfb_l  = [0 4 8 12 16 20 24 30 36 44 52 62 74 90 110 134 162 196 238 288 342 418 576];
    cfg.sfb_s  = [0 4 8 12 16 22 30 40 52 66 84 106 136 192];
    cfg.pretab = [0 0 0 0 0 0 0 0 0 0 0 1 1 1 1 2 2 3 3 3 2];
    cfg.scfsi_bands = {1:6, 7:11, 12:16, 17:21};
    assert(cfg.sfb_l(end) == 576 && cfg.sfb_s(end) == 192, 'Error en SFB.');

    % --- 5) Particiones psicoacusticas (~1/3 Bark sobre FFT de 1024) ---
    f_bins = (0:511)' * (fs / 1024);
    z_bins = 13*atan(0.00076*f_bins) + 3.5*atan((f_bins/7500).^2);
    part_idx = zeros(512, 1);
    b = 1; z_start = z_bins(1);
    for k_idx = 1:512
        if (z_bins(k_idx) - z_start) >= 1/3 && k_idx > 1
            b = b + 1; z_start = z_bins(k_idx);
        end
        part_idx(k_idx) = b;
    end
    cfg.part_idx = part_idx;
    cfg.n_part   = b;
    cfg.z_part   = accumarray(part_idx, z_bins, [b 1], @mean);
    cfg.f_part   = accumarray(part_idx, f_bins, [b 1], @mean);
    cfg.n_b      = accumarray(part_idx, 1, [b 1], @sum);

    % Umbral absoluto Tq(f) en dB SPL (acotado para f=0)
    f_safe = max(cfg.f_part, 20);
    cfg.Tq_part = 3.64*(f_safe/1000).^(-0.8) ...
                - 6.5*exp(-0.6*(f_safe/1000 - 3.3).^2) ...
                + 1e-3*(f_safe/1000).^4;

    % Matriz de funcion de dispersion (Schroeder / ISO Modelo II)
    dz = cfg.z_part.' - cfg.z_part; % destino - fuente
    tmpx = dz .* (1.05*(dz < 0) + 1.0*(dz >= 0));
    tmpy = 15.811389 + 7.5*(tmpx + 0.474) - 17.5*sqrt(1 + (tmpx + 0.474).^2);
    S_db = tmpy;
    S_lin = 10.^(S_db / 10);
    S_lin(S_db < -60) = 0;
    cfg.spread_mat = S_lin;
    cfg.spread_norm = sum(S_lin, 1).';
end