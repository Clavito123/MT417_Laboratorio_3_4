function crc = crc16_mp3(bits)
% CRC16_MP3 Polinomio x^16 + x^15 + x^2 + 1 (0x8005), registro inicial 0xFFFF
    crc = uint16(65535);
    poly = uint16(32773); % 0x8005
    for k = 1:numel(bits)
        msb = bitget(crc, 16);
        crc = bitshift(crc, 1);
        if xor(logical(msb), logical(bits(k)))
            crc = bitxor(crc, poly);
        end
    end
end