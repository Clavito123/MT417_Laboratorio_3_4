#ifndef IMA_ADPCM_H
#define IMA_ADPCM_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
#define IMA_BYTES 256
#define IMA_SAMPLES 505
/* Mono: input 505 samples, output 256 bytes. Index carried between blocks. */
int ima_encode(const int16_t *pcm, uint8_t *block, int *index);
/* Returns 0 on success, -1 for invalid header/arguments. */
int ima_decode(const uint8_t *block, int16_t *pcm);
#ifdef __cplusplus
}
#endif
#endif
