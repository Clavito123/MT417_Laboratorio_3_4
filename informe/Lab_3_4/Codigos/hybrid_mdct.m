function [xr, st] = hybrid_mdct(S, blockType, st, cfg)
% HYBRID_MDCT MDCT largo (18) / corto (3x6) con inversion de frecuencia
    xr = zeros(576, 1);
    S_inv = S;
    S_inv(2:2:18, 2:2:32) = -S_inv(2:2:18, 2:2:32);
    Z36 = [st.mdct_prev; S_inv];
    st.mdct_prev = S_inv;

    for sb = 1:32
        z = Z36(:, sb);
        if blockType ~= 2
            zw = z .* cfg.win_mdct(:, blockType + 1);
            xr((sb-1)*18 + (1:18)) = cfg.C_mdct18 * zw;
        else
            tmp = zeros(18, 1);
            for w = 0:2
                seg = z(7 + 6*w : 18 + 6*w) .* cfg.win_short;
                tmp(w + 1 : 3 : 18) = cfg.C_mdct6 * seg;
            end
            xr((sb-1)*18 + (1:18)) = tmp;
        end
    end
end