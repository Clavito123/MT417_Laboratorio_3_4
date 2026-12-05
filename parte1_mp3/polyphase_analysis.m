function [S, st] = polyphase_analysis(pcm, gr, st, cfg)
% POLYPHASE_ANALYSIS Banco polifasico de 32 subbandas (salida 18x32 por granulo)
    pcm = pcm(:);
    S = zeros(18, 32);
    offset = (gr - 1) * 576;
    X = st.fifo_ana;
    for sb_step = 1:18
        idx = offset + (sb_step - 1)*32 + (1:32);
        X = [flipud(pcm(idx)); X(1:480)];
        Z = cfg.C .* X;
        Y = sum(reshape(Z, 64, 8), 2);
        S(sb_step, :) = (cfg.M * Y).';
    end
    st.fifo_ana = X;
end