function [S_out, st] = hybrid_imdct(xr, blockType, st, cfg)
% HYBRID_IMDCT IMDCT con solapamiento-suma (OLA) e inversion de frecuencia
    S_out = zeros(18, 32);
    for sb = 1:32
        x_sb = xr((sb-1)*18 + (1:18));
        if blockType ~= 2
            raw36 = (cfg.C_imdct18 * x_sb) .* cfg.win_mdct(:, blockType + 1);
        else
            raw36 = zeros(36, 1);
            for w = 0:2
                x_w = x_sb(w+1 : 3 : 18);
                seg12 = (cfg.C_imdct6 * x_w) .* cfg.win_short;
                raw36(7+6*w : 18+6*w) = raw36(7+6*w : 18+6*w) + seg12;
            end
        end
        S_out(:, sb) = raw36(1:18) + st.imdct_ola(:, sb);
        st.imdct_ola(:, sb) = raw36(19:36);
    end
    % Inversion de frecuencia reciproca
    S_out(2:2:18, 2:2:32) = -S_out(2:2:18, 2:2:32);
end