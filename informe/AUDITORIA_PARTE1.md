# Revisión estática del RAR recibido
- 17 scripts MATLAB, 3 WAV, 5 figuras PDF, tabla TeX, fuente LaTeX y PDF de 18 páginas. Originales copiados íntegramente en `prism-uploads/Lab_3_4.zip` (archivo histórico conservado del proyecto original, con CRC coincidente con el RAR recibido).
- P1: falta C_iso11172.txt; mp3_config.m usa sinc-Blackman de respaldo. No afirmar SNR >90 dB ni rechazo normativo sin logs y tablas.
- P2: psymodel2.m solo calcula FFT 1024; particiones y mapeo SFB aproximados; no verifica 256.
- P3: run_p3 comprueba tres sumas de cuadrados, no todas las transiciones ni término cruzado. Rehacer pre-eco tras validar síntesis y escala.
- P4: outer_loop.m estima longitud Huffman; no codifica tablas exactas. Revisar scfsi y reserva real. No hay registros de MSE ni redundancia.
- P5: no se recibieron MP3 ni codificador/decodificador completo desde archivo; run_p5 no se llama en main_parte1. La inyección BER usa longitud fija 418 bytes; corregir parser y conteo real.
- P6: tabla original contiene SNR negativas (aprox. -52 a -54 dB), mientras PDF/TeX originales reportan SNR positivas (15–48 dB). No mezclar ni reemplazar sin ejecutar. Se usa tabla separada como dato preliminar; format_frame recibe ceros en evaluación. MUSHRA en run_p6 usa matriz explícitamente de ejemplo; no hay encuestas ni resultados de referencia. La figura original P6 no se usa en el cuerpo. No se ejecutó MATLAB ni se certificó conformidad ISO.
- Audios: comprobar si música y transitorios son grabaciones o señales sintéticas (main incluye generadores de respaldo); no afirmar su procedencia sin confirmación.
- Preservación: código MATLAB original no editado; main escribe en Lab_3_4/informe/figuras, así que ejecutar sobre una copia o rama y mantener el histórico.
