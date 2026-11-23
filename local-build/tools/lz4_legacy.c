/*
 * AERA Recovery Clyra — Native LZ4 Legacy Compressor
 * Engineered for zero-dependency local builds on ARM64 / Android Termux.
 * Compresses raw CPIO ramdisks into Android boot header v3/v4 compatible LZ4 legacy streams.
 *
 * Magic: 0x184C2102 (Little-Endian: 0x02, 0x21, 0x4C, 0x18)
 * Block Header: 32-bit unsigned little-endian block size
 * Default Block Size: 8MB (8388608 bytes)
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

#define CHUNK_SIZE (8 * 1024 * 1024)
#define HASH_LOG 16
#define HASH_SIZE (1 << HASH_LOG)

static inline uint32_t hash4(const uint8_t *p) {
    uint32_t v = (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
    return (v * 2654435761U) >> (32 - HASH_LOG);
}

static size_t compress_block(const uint8_t *src, size_t src_len, uint8_t *dst) {
    if (src_len == 0) return 0;
    const uint8_t *ip = src;
    const uint8_t *anchor = src;
    const uint8_t *iend = src + src_len;
    const uint8_t *mflimit = iend - 12;
    uint8_t *op = dst;
    
    int32_t table[HASH_SIZE];
    for (int i = 0; i < HASH_SIZE; i++) table[i] = -65536;
    
    while (ip < mflimit) {
        uint32_t h = hash4(ip);
        const uint8_t *ref = src + table[h];
        table[h] = (int32_t)(ip - src);
        
        if (ref >= src && (ip - ref) < 65535 && memcmp(ref, ip, 4) == 0) {
            size_t lit_len = ip - anchor;
            const uint8_t *match_start = ip;
            ip += 4; ref += 4;
            while (ip < iend && *ip == *ref) { ip++; ref++; }
            size_t match_len = ip - match_start;
            
            uint8_t *token = op++;
            uint8_t t_lit = (lit_len >= 15) ? 15 : (uint8_t)lit_len;
            uint8_t t_mat = (match_len - 4 >= 15) ? 15 : (uint8_t)(match_len - 4);
            *token = (t_lit << 4) | t_mat;
            
            if (lit_len >= 15) {
                size_t l = lit_len - 15;
                while (l >= 255) { *op++ = 255; l -= 255; }
                *op++ = (uint8_t)l;
            }
            memcpy(op, anchor, lit_len);
            op += lit_len;
            
            uint16_t offset = (uint16_t)(match_start - (ref - (match_len)));
            op[0] = (uint8_t)(offset & 0xFF);
            op[1] = (uint8_t)((offset >> 8) & 0xFF);
            op += 2;
            
            if (match_len - 4 >= 15) {
                size_t m = match_len - 4 - 15;
                while (m >= 255) { *op++ = 255; m -= 255; }
                *op++ = (uint8_t)m;
            }
            anchor = ip;
        } else {
            ip++;
        }
    }
    
    size_t lit_len = iend - anchor;
    uint8_t *token = op++;
    uint8_t t_lit = (lit_len >= 15) ? 15 : (uint8_t)lit_len;
    *token = (t_lit << 4);
    if (lit_len >= 15) {
        size_t l = lit_len - 15;
        while (l >= 255) { *op++ = 255; l -= 255; }
        *op++ = (uint8_t)l;
    }
    memcpy(op, anchor, lit_len);
    op += lit_len;
    return op - dst;
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "AERA Recovery LZ4 Legacy Compressor\n");
        fprintf(stderr, "Usage: %s <input_raw_cpio> <output_lz4>\n", argv[0]);
        return 1;
    }
    FILE *in = fopen(argv[1], "rb");
    if (!in) { perror("fopen input"); return 1; }
    FILE *out = fopen(argv[2], "wb");
    if (!out) { perror("fopen output"); fclose(in); return 1; }
    
    uint32_t magic = 0x184C2102; // LZ4 legacy magic
    fwrite(&magic, 1, 4, out);
    
    uint8_t *in_buf = malloc(CHUNK_SIZE);
    uint8_t *out_buf = malloc(CHUNK_SIZE * 2);
    if (!in_buf || !out_buf) {
        fprintf(stderr, "Memory allocation failure\n");
        fclose(in); fclose(out);
        return 2;
    }
    
    size_t read_bytes;
    size_t total_in = 0;
    size_t total_out = 4;
    while ((read_bytes = fread(in_buf, 1, CHUNK_SIZE, in)) > 0) {
        total_in += read_bytes;
        size_t comp_sz = compress_block(in_buf, read_bytes, out_buf);
        uint32_t blk_sz = (uint32_t)comp_sz;
        fwrite(&blk_sz, 1, 4, out);
        fwrite(out_buf, 1, comp_sz, out);
        total_out += 4 + comp_sz;
    }
    
    printf("[LZ4 Legacy] Compression complete: %zu bytes -> %zu bytes (ratio: %.2f%%)\n",
           total_in, total_out, (double)total_out * 100.0 / (total_in ? total_in : 1));
    
    free(in_buf);
    free(out_buf);
    fclose(in);
    fclose(out);
    return 0;
}
