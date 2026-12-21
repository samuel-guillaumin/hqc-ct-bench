build: gcc-13 -O2 -g -std=c99 -I/home/user/opt/valgrind-3.22.0-varlat/include -o /home/user/hqc_build/selftest/varlat_selftest /mnt/c/Users/user/Desktop/hqc_crypto/tools/selftest/varlat_selftest.c
--- objdump of do_div
00000000000014c0 <do_div>:
    14c0:	mov    %edi,%eax
    14c2:	xor    %edx,%edx
    14c4:	div    %esi
    14c6:	ret
