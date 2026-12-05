function [gi, st] = outer_loop(xr, xmin, blockType, avg_bits, st, cfg)
% OUTER_LOOP Lazos externo e interno, preflag, scalefac_scale y reserva de bits
    sf = zeros(21, 1);
    preflag = 0; sf_scale = 0;
    % Uso de reserva de bits (tope 4088 bits = 511 bytes)
    target_bits = min(avg_bits + round(0.6*st.reservoir), avg_bits + 1200);
    target_bits = max(200, target_bits);

    nmr_init = zeros(21,1);
    best_over = 22; best_gi = struct();

    for iter = 1:30
        sfm = 0.5 + 0.5*sf_scale;
        xr_scaled = xr;
        for s = 1:21
            idx = (cfg.sfb_l(s)+1) : cfg.sfb_l(s+1);
            gain = 2^(sfm * (sf(s) + preflag * cfg.pretab(s)));
            xr_scaled(idx) = xr(idx) * gain;
        end

        % Lazo interno con busqueda binaria (8 iteraciones)
        [gg, is_q, huff_bits] = inner_loop_bin_fast(xr_scaled, target_bits);

        % Recuantificacion normativa Ec. (10)
        xr_rec = zeros(576, 1);
        dist = zeros(21, 1);
        for s = 1:21
            idx = (cfg.sfb_l(s)+1) : cfg.sfb_l(s+1);
            step = 2^((gg - 210)/4) * 2^(-sfm*(sf(s) + preflag*cfg.pretab(s)));
            xr_rec(idx) = sign(is_q(idx)) .* (abs(is_q(idx)).^(4/3)) * step;
            dist(s) = sum((xr(idx) - xr_rec(idx)).^2);
        end
        nmr = 10*log10((dist + 1e-18) ./ (xmin + 1e-18));
        if iter == 1, nmr_init = nmr; end

        viol = (dist > xmin);
        n_over = sum(viol);
        if n_over < best_over
            best_over = n_over;
            best_gi = struct('global_gain',gg,'is_q',is_q,'xr_rec',xr_rec, ...
                             'sf',sf,'preflag',preflag,'sf_scale',sf_scale, ...
                             'bits',huff_bits,'nmr_init',nmr_init,'nmr_final',nmr, ...
                             'blockType',blockType);
        end

        % Tres condiciones de parada normativas
        if n_over == 0, break; end
        if all(sf > 0), break; end
        sf_max = [15*ones(11,1); 7*ones(10,1)];
        if any(sf(viol) >= sf_max(viol)), break; end

        % Activar preflag si fallan bandas altas (s >= 12)
        if preflag == 0 && sum(viol(12:21)) >= 4
            preflag = 1;
        else
            sf(viol) = sf(viol) + 1;
        end
        if iter == 15 && sf_scale == 0
            sf_scale = 1;
        end
    end

    gi = best_gi;
    % Actualizar reserva de bits (acotada a [0, 4088])
    st.reservoir = min(4088, max(0, st.reservoir + (avg_bits - gi.bits)));
end

function [gg, is_q, used_bits] = inner_loop_bin_fast(xr_scaled, max_bits)
    lo = 0; hi = 255; gg = 255;
    is_q = zeros(576,1); used_bits = 0;
    while lo <= hi
        mid = floor((lo + hi)/2);
        step = 2^((mid - 210)/4);
        is_abs = max(0, round((abs(xr_scaled)/step).^(3/4) - 0.0946));
        if max(is_abs) > 8206, lo = mid + 1; continue; end
        b = estimate_huffman_bits(is_abs);
        if b <= max_bits
            gg = mid; is_q = is_abs .* sign(xr_scaled); used_bits = b;
            hi = mid - 1;
        else
            lo = mid + 1;
        end
    end
end

function bits = estimate_huffman_bits(is_abs)
% Particion big_values / count1 / rzero con conteo exacto de signos y linbits
    nz = find(is_abs > 0, 1, 'last');
    if isempty(nz), bits = 0; return; end
    nz = nz + mod(nz, 2);
    % Zona count1 desde el final hacia atras (valores <= 1 en cuadruplas)
    c1_start = nz;
    while c1_start >= 4 && all(is_abs(c1_start-3:c1_start) <= 1)
        c1_start = c1_start - 4;
    end
    bv = is_abs(1:c1_start);
    c1 = is_abs(c1_start+1:nz);
    % Bits aproximados coherentes con tablas ISO (reemplazar por tabla exacta)
    bits_bv = sum(ceil(log2(bv + 1.5)) + (bv > 0) + 2*(bv >= 15).*ceil(log2(max(1, bv-14))));
    bits_c1 = numel(c1)*1.25 + sum(c1 > 0);
    bits = round(bits_bv + bits_c1);
end