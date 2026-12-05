#include "ima_adpcm.h"
static const int32_t step_table[89] = {7,8,9,10,11,12,13,14,16,17,19,21,
    23,25,28,31,34,37,41,45,50,55,60,66,
    73,80,88,97,107,118,130,143,157,173,190,209,
    230,253,279,307,337,371,408,449,494,544,598,658,
    724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,
    2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,
    7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,
    22385,24623,27086,29794,32767};
static const int8_t index_table[8] = {-1,-1,-1,-1,2,4,6,8};
static int clamp_index(int i) { return i<0?0:i>88?88:i; }
static int32_t clip16(int32_t x) { return x<-32768?-32768:x>32767?32767:x; }
/* Integer IMA convention: truncate each shifted term separately. */
static int32_t update(uint8_t code, int32_t pred, int *idx) {
    int32_t s=step_table[*idx], d=s>>3;
    if(code&4) d+=s;
    if(code&2) d+=s>>1;
    if(code&1) d+=s>>2;
    pred=clip16(pred+((code&8)?-d:d));
    *idx=clamp_index(*idx+index_table[code&7]);
    return pred;
}
int ima_encode(const int16_t *pcm, uint8_t *block, int *index) {
    if(!pcm || !block || !index || *index<0 || *index>88) return -1;
    int i=*index; int32_t pred=pcm[0]; uint16_t u=(uint16_t)pcm[0];
    block[0]=(uint8_t)u; block[1]=(uint8_t)(u>>8); block[2]=(uint8_t)i; block[3]=0;
    for(int n=1;n<IMA_SAMPLES;n++) {
        int32_t d=(int32_t)pcm[n]-pred, s=step_table[i]; uint8_t code=0;
        if(d<0){code=8; d=-d;}
        if(d>=s){code|=4; d-=s;}
        if(d>=(s>>1)){code|=2; d-=s>>1;}
        if(d>=(s>>2)) code|=1;
        pred=update(code,pred,&i);
        int b=4+(n-1)/2;
        if((n&1)!=0) block[b]=code; else block[b]|=(uint8_t)(code<<4);
    }
    *index=i; return 0;
}
int ima_decode(const uint8_t *block, int16_t *pcm) {
    if(!block || !pcm || block[2]>88 || block[3]!=0) return -1;
    int i=block[2]; int32_t pred=(int32_t)block[0]+256*(int32_t)block[1];
    if(pred>=32768) pred-=65536;
    pcm[0]=(int16_t)pred;
    for(int n=1;n<IMA_SAMPLES;n++) {
        uint8_t b=block[4+(n-1)/2];
        uint8_t code=(n&1)?(b&15):(b>>4);
        pred=update(code,pred,&i); pcm[n]=(int16_t)pred;
    }
    return 0;
}
