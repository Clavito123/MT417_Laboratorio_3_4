function xr = alias_reduction(xr, blockType, cfg, is_inverse)
% ALIAS_REDUCTION Aplica las 8 mariposas en las 31 fronteras (solo bloques largos)
% is_inverse = false (codificador), true (decodificador: matriz transpuesta)
    if nargin < 4, is_inverse = false; end
    if blockType == 2, return; end
    sgn = 1 - 2*double(is_inverse); % +1 codificador, -1 decodificador
    for s = 1:31
        for i = 0:7
            idx1 = 18*s - i;      % 18*s - 1 - i en 0-based
            idx2 = 18*s + 1 + i;  % 18*s + i en 0-based
            u = xr(idx1); v = xr(idx2);
            cs = cfg.cs(i+1); ca = sgn * cfg.ca(i+1);
            xr(idx1) =  u*cs + v*ca;
            xr(idx2) = -u*ca + v*cs;
        end
    end
end