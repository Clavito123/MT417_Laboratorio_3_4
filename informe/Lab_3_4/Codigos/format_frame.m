function [frame_bytes, st] = format_frame(main_data_bits, side_info_bits, st, cfg, use_crc)
% FORMAT_FRAME Empaqueta cabecera 32 bits, CRC-16, side_info y padding (MSB primero)
    if nargin < 5, use_crc = false; end
    % Regla de padding exacto: 144 * R / fs
    exact_bytes = 144 * cfg.bitrate / cfg.fs;
    base_bytes  = floor(exact_bytes);
    st.pad_acc  = st.pad_acc + (exact_bytes - base_bytes);
    pad_bit = 0;
    if st.pad_acc >= 1.0 - 1e-9
        pad_bit = 1;
        st.pad_acc = st.pad_acc - 1.0;
    end
    frame_len = base_bytes + pad_bit;

    % Indice de tasa ISO/IEC 11172-3 Layer III
    rates = [0 32 40 48 56 64 80 96 112 128 160 192 224 256 320]*1000;
    br_idx = find(rates == cfg.bitrate, 1) - 1;

    % Cabecera de 32 bits (mono, 44.1 kHz -> sfreq=00, mode=11)
    hdr = [ones(1,12), 1, 0, 1, double(~use_crc), ...
           dec2bits_msb(br_idx, 4), 0, 0, pad_bit, 0, 1, 1, 0, 0, 0, 1, 0, 0];

    crc_bits = [];
    if use_crc
        crc_val = crc16_mp3([hdr(17:32), side_info_bits(1:136)]);
        crc_bits = dec2bits_msb(double(crc_val), 16);
    end

    header_and_side = [hdr, crc_bits, side_info_bits];
    n_main_bits = frame_len*8 - numel(header_and_side);
    if numel(main_data_bits) < n_main_bits
        main_padded = [main_data_bits, zeros(1, n_main_bits - numel(main_data_bits))];
    else
        main_padded = main_data_bits(1:n_main_bits);
    end
    all_bits = [header_and_side, main_padded];
    frame_bytes = pack_bits_msb(all_bits);
end

function b = dec2bits_msb(val, nbits)
    b = double(bitget(uint32(val), nbits:-1:1));
end

function bytes = pack_bits_msb(bits)
    bits = bits(:);
    rem_b = mod(numel(bits), 8);
    if rem_b ~= 0, bits = [bits; zeros(8 - rem_b, 1)]; end
    M = reshape(bits, 8, []);
    weights = [128 64 32 16 8 4 2 1];
    bytes = uint8(weights * M);
end