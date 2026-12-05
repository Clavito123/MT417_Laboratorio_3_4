# MT417 — Laboratorio 3–4 de Procesamiento Digital de Señales

Universidad Nacional de Ingeniería · Ingeniería Mecatrónica · 2026-II.

Repositorio del trabajo grupal: codificación perceptual MP3, procesamiento de audio con ESP32 e investigación sobre wavelets.

**Acceso:** se recomienda un repositorio privado, compartido con el docente. Contiene grabaciones de voz, imágenes del montaje, datos identificativos en el informe y comprobantes de compra. No publicar sin autorización de los participantes y revisión de privacidad.

## Organización

| Carpeta | Contenido |
|---|---|
| `parte1_mp3/` | 17 scripts y funciones MATLAB del grupo. |
| `parte2_firmware/` | Sketches independientes ESP32 y códigos extraídos de documentos, organizados por problema. |
| `hardware/` | Pines, alimentación, plano de conexiones, comprobantes y foto del montaje. |
| `datos/` | Señales WAV, archivos ADPCM y MP3 de referencia, mediciones, gráficas, scripts y evidencia. |
| `informe/` | Fuente LaTeX final, `main.tex`, recursos, anexos y PDF compilado. |
| `referencias/` | Guía del laboratorio y hoja de datos INMP441. |

El ZIP incluye además `respaldo_local/` con archivos originales e históricos relevantes, excluido de Git para no duplicar entregas. La fuente original de Prism se conserva dentro de `informe/` con sus rutas; solo se omitió el ZIP interno redundante `prism-uploads/Lab_3_4.zip` (su contenido está en los archivos de la Parte I y en los respaldos).

## Reproducibilidad

- Parte I: en MATLAB R2021b o superior, ejecutar `parte1_mp3/main_parte1.m`. La copia del script dirige las figuras regeneradas a `datos/parte1_resultados/regenerados/`, sin sobrescribir las figuras del informe. Los WAV de entrada están directamente en `datos/`. La ejecución MATLAB no ha sido verificada en esta integración y se mantienen las limitaciones del archivo `informe/AUDITORIA_PARTE1.md` (incluida la tabla normativa faltante).
- Parte II: Arduino IDE 2.3.11, Arduino-ESP32 3.3.12 para P10, placa ESP32 Dev Module, CPU 240 MHz. Abrir los `.ino` desde sus carpetas, junto a sus `.c` y `.h`. Los sketches son pruebas independientes, no un firmware integrado. P7 extraído de la documentación del compañero menciona 3.3.13 y ESP-DSP; no se ha recompilado. No asumir que fragmentos P8/P9 constituyen firmware completo.
- P10: originales en `datos/parte2/P10/originales/`; los scripts y cuadernos de cada inciso están en esa rama o en `parte2_firmware/P10/`. Algunos scripts requieren seleccionar archivos o ajustar rutas según sus instrucciones originales. P10(a) y P10(d) tienen evidencia física; P10(c) fue validado también mediante benchmark. MP3 de LAME es referencia externa.
- P13: teoría y verificación en computadora en `datos/parte3/P13/`, no prueba embebida.
- Informe: desde `informe/`, ejecutar `pdflatex -interaction=nonstopmode -halt-on-error main.tex` dos veces; o abrir `informe/main.tex` con la carpeta `informe/` como raíz del proyecto LaTeX. PDF de entrega: `informe/MT417_L34_Informe_Actualizado.pdf` (renombrar según grupo).

## Estado y limitaciones

Consultar `ESTADO_ENTREGA.md`, `informe/LEEME_ENTREGA.md` y `informe/AUDITORIA_PARTE1.md`. No se han creado resultados experimentales ni completado pruebas pendientes por simulación. El historial Git debe corresponder a aportes reales de los integrantes: no se reconstruyen ni se inventan commits previos.
