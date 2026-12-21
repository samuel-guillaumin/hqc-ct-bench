/* Phase 3 shim: the 6 public OpenSSL 3 prototypes used by HQC's lib/nist-rng/rng.c (AES-256-ECB through EVP).
   libssl-dev (headers) is not installed in this WSL; the runtime libcrypto.so.3 is, and we link against it.
   Self-check: the unmodified upstream tree must regenerate the official KAT files byte for byte. */
#ifndef PHASE3_SHIM_OPENSSL_EVP_H
#define PHASE3_SHIM_OPENSSL_EVP_H
#include <stdio.h>
typedef struct evp_cipher_ctx_st EVP_CIPHER_CTX;
typedef struct evp_cipher_st EVP_CIPHER;
typedef struct engine_st ENGINE;
EVP_CIPHER_CTX *EVP_CIPHER_CTX_new(void);
void EVP_CIPHER_CTX_free(EVP_CIPHER_CTX *ctx);
const EVP_CIPHER *EVP_aes_256_ecb(void);
int EVP_EncryptInit_ex(EVP_CIPHER_CTX *ctx, const EVP_CIPHER *type, ENGINE *impl, const unsigned char *key,
                       const unsigned char *iv);
int EVP_EncryptUpdate(EVP_CIPHER_CTX *ctx, unsigned char *out, int *outl, const unsigned char *in, int inl);
void ERR_print_errors_fp(FILE *fp);
#endif
