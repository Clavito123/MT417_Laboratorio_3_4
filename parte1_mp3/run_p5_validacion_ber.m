function run_p5_validacion_ber(mp3_file)
% Valida interoperabilidad con FFmpeg e inyecta errores BER = 1e-5 y 1e-4
    if exist(mp3_file, 'file')
        [status, cmdout] = system(sprintf('ffmpeg -v error -i "%s" -f null -', mp3_file));
        if status == 0 && isempty(strtrim(cmdout))
            fprintf('[P5c] Interoperabilidad FFmpeg: OK (sin errores).\n');
        else
            fprintf('[P5c] Mensajes FFmpeg:\n%s\n', cmdout);
        end

        % Inyeccion de errores en main_data (dejando intactas cabeceras cada trama)
        raw = fread(fopen(mp3_file, 'rb'), Inf, 'uint8=>uint8'); fclose('all');
        for ber = [1e-5, 1e-4]
            rng(7);
            n_bits = numel(raw) * 8;
            flips  = find(rand(n_bits, 1) < ber);
            corrupt = raw;
            for f_idx = flips.'
                byte_i = floor((f_idx-1)/8) + 1;
                bit_i  = mod(f_idx-1, 8) + 1;
                % Evitar corromper los primeros 21 bytes de cabecera/side_info
                if mod(byte_i - 1, 418) >= 21
                    corrupt(byte_i) = bitxor(corrupt(byte_i), uint8(2^(bit_i-1)));
                end
            end
            out_ber = strrep(mp3_file, '.mp3', sprintf('_ber_%.0e.mp3', ber));
            fid = fopen(out_ber, 'wb'); fwrite(fid, corrupt, 'uint8'); fclose(fid);
            fprintf('[P5d] Generado %s (%d bits invertidos en main_data)\n', ...
                    out_ber, numel(flips));
        end
    end
end