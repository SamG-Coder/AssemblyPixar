# Sequential baseline JPEG, interleaved 4:4:4. A full JPEG in every AVI sample.
.section .rdata,"dr"
order:
.byte 0,1,8,16,9,2,3,10,17,24,32,25,18,11,4,5
.byte 12,19,26,33,40,48,41,34,27,20,13,6,7,14,21,28
.byte 35,42,49,56,57,50,43,36,29,22,15,23,30,37,44,51
.byte 58,59,52,45,38,31,39,46,53,60,61,54,47,55,62,63
# Low-frequency detail is intentionally given extra precision
qtable:
.byte 2,1,1,2,3,5,6,7
.byte 1,1,2,2,3,7,7,7
.byte 2,2,2,3,5,7,8,7
.byte 2,2,3,4,6,10,10,7
.byte 2,3,4,7,8,12,12,9
.byte 3,4,7,8,10,12,13,11
.byte 6,8,9,10,12,14,14,12
.byte 8,11,11,11,13,12,12,12
.p2align 5
basis:
.float 0.35355339,0.35355339,0.35355339,0.35355339,0.35355339,0.35355339,0.35355339,0.35355339
.float 0.49039264,0.41573481,0.27778512,0.09754516,-0.09754516,-0.27778512,-0.41573481,-0.49039264
.float 0.46193977,0.19134172,-0.19134172,-0.46193977,-0.46193977,-0.19134172,0.19134172,0.46193977
.float 0.41573481,-0.09754516,-0.49039264,-0.27778512,0.27778512,0.49039264,0.09754516,-0.41573481
.float 0.35355339,-0.35355339,-0.35355339,0.35355339,0.35355339,-0.35355339,-0.35355339,0.35355339
.float 0.27778512,-0.49039264,0.09754516,0.41573481,-0.41573481,-0.09754516,0.49039264,-0.27778512
.float 0.19134172,-0.46193977,0.46193977,-0.19134172,-0.19134172,0.46193977,-0.46193977,0.19134172
.float 0.09754516,-0.27778512,0.41573481,-0.49039264,0.49039264,-0.41573481,0.27778512,-0.09754516
maskFF: .long 255
wr: .float 0.299
wg: .float 0.587
wb: .float 0.114
wc: .float 128
cbFactor: .float 0.5643341
crFactor: .float 0.71326676
.data
jpegHead:
    .byte 255,216,255,224,0,16
    .ascii "JFIF"
    .byte 0,1,1,0,0,1,0,1,0,0
    .byte 255,219,0,67,0
zigQ: .zero 64
    .byte 255,192,0,17,8,H>>8,H&255,W>>8,W&255,3
    .byte 1,0x11,0,2,0x11,0,3,0x11,0
    .byte 255,196,0,31,0
dcLengths:
    .byte 0,1,5,1,1,1,1,1,1,0,0,0,0,0,0,0
    .byte 0,1,2,3,4,5,6,7,8,9,10,11
    .byte 255,196,0,181,16
acLengths:
    # One canonical AC tree. Short codes for sparse high-quality frames.
    .byte 0,2,1,3,3,0,4,0,0,0,0,149,0,0,0,0
    .byte 0,1,2,3,17,4,5,33,18,6,49,65,81
    .byte 240
    .set run,0
    .rept 16
       .set bits,1
       .rept 10
           .if !((run==0 && bits<=6) || (run==1 && bits<=2) || (run>=2 && run<=5 && bits==1))
               .byte run*16+bits
           .endif
           .set bits,bits+1
       .endr
       .set run,run+1
    .endr
    .byte 255,218,0,12,3,1,0,2,0,3,0,0,63,0
jpegStart:
.set JLEN,jpegStart-jpegHead
.bss
.p2align 5
quant: .zero 256
tableDC: .zero 1024
tableAC: .zero 1024
blocks: .zero 768
coeffs: .zero 256
prior: .zero 12
rows: .long 0
cols: .long 0
.text
# Convert histogram + ordered symbols into (length << 16) | prefix
huffman:
    lea rdx,[rsi+16]
    xor eax,eax
    mov ecx,1
1:  movzx r8d,byte ptr [rsi+rcx-1]
    test r8d,r8d
    jz 3f
2:  movzx r9d,byte ptr [rdx]
    inc rdx
    mov [rdi+r9*4],ax
    mov [rdi+r9*4+2],cx
    inc eax
    dec r8d
    jne 2b
3:  shl eax,1
    inc ecx
    cmp ecx,17
    jb 1b
    ret
initJPEG:
    lea rsi,[rip+dcLengths]
    lea rdi,[rip+tableDC]
    call huffman
    lea rsi,[rip+acLengths]
    lea rdi,[rip+tableAC]
    call huffman
    lea rsi,[rip+order]
    lea rdi,[rip+zigQ]
    lea rdx,[rip+qtable]
    lea r8,[rip+quant]
    xor ecx,ecx
    mov eax,1
    cvtsi2ss xmm0,eax
1:  movzx eax,byte ptr [rsi+rcx]
    movzx r9d,byte ptr [rdx+rax]
    mov [rdi+rcx],r9b
    cvtsi2ss xmm1,r9d
    movaps xmm2,xmm0
    divss xmm2,xmm1
    movss [r8+rax*4],xmm2
    inc ecx
    cmp ecx,64
    jb 1b
    ret

# Separable cosine transform. Each instruction works on eight columns.
.macro transform
    .set row,0
    .irp dst,ymm8,ymm9,ymm10,ymm11,ymm12,ymm13,ymm14,ymm15
        vbroadcastss \dst,[rip+basis+row]
        vmulps \dst,\dst,[r8]
        .set col,1
        .rept 7
            vbroadcastss ymm0,[rip+basis+row+col*4]
            vfmadd231ps \dst,ymm0,[r8+col*32]
            .set col,col+1
        .endr
        .set row,row+32
    .endr
    vunpcklps ymm0,ymm8,ymm9
    vunpckhps ymm1,ymm8,ymm9
    vunpcklps ymm2,ymm10,ymm11
    vunpckhps ymm3,ymm10,ymm11
    vunpcklps ymm4,ymm12,ymm13
    vunpckhps ymm5,ymm12,ymm13
    vunpcklps ymm6,ymm14,ymm15
    vunpckhps ymm7,ymm14,ymm15
    vshufps ymm8,ymm0,ymm2,0x44
    vshufps ymm9,ymm0,ymm2,0xee
    vshufps ymm10,ymm1,ymm3,0x44
    vshufps ymm11,ymm1,ymm3,0xee
    vshufps ymm12,ymm4,ymm6,0x44
    vshufps ymm13,ymm4,ymm6,0xee
    vshufps ymm14,ymm5,ymm7,0x44
    vshufps ymm15,ymm5,ymm7,0xee
    vperm2f128 ymm0,ymm8,ymm12,0x20
    vperm2f128 ymm1,ymm9,ymm13,0x20
    vperm2f128 ymm2,ymm10,ymm14,0x20
    vperm2f128 ymm3,ymm11,ymm15,0x20
    vperm2f128 ymm4,ymm8,ymm12,0x31
    vperm2f128 ymm5,ymm9,ymm13,0x31
    vperm2f128 ymm6,ymm10,ymm14,0x31
    vperm2f128 ymm7,ymm11,ymm15,0x31
.endm
# Append eax (edx bits) to ebx, which has ecx valid low bits.
putBits:
    shlx ebx,ebx,edx
    or ebx,eax
    add ecx,edx
    cmp ecx,8
    jb 3f
1:  sub ecx,8
    shrx edx,ebx,ecx
    mov [rdi],dl
    inc rdi
    cmp dl,255
    jne 2f
    mov byte ptr [rdi],0
    inc rdi
2:  cmp ecx,8
    jae 1b
3:  ret
# Non-zero signed amplitude in eax. r9 is the code table; r12d the run << 4
amplitude:
    mov edx,eax
    sar edx,31
    mov r11d,eax
    xor r11d,edx
    sub r11d,edx
    bsr r11d,r11d
    inc r11d
    add eax,edx
    bzhi eax,eax,r11d
    add r12d,r11d
    movzx edx,word ptr [r9+r12*4]
    shlx edx,edx,r11d
    or eax,edx
    movzx edx,word ptr [r9+r12*4+2]
    add edx,r11d
    jmp putBits
jpeg:
    lea rdi,[rip+packet+8]
    lea rsi,[rip+jpegHead]
    mov ecx,offset JLEN
    rep movsb
    lea r15,[rip+rgba]
    lea r14,[rip+prior]
    mov qword ptr [r14],0
    mov dword ptr [r14+8],0
    mov dword ptr [rip+rows],H/8
    xor ecx,ecx
    xor ebx,ebx
eachRow:
    mov dword ptr [rip+cols],W/8
eachUnit:
    lea r8,[rip+blocks]
    vpbroadcastd ymm8,[rip+maskFF]
    vbroadcastss ymm9,[rip+wr]
    vbroadcastss ymm10,[rip+wg]
    vbroadcastss ymm11,[rip+wb]
    vbroadcastss ymm12,[rip+wc]
    vbroadcastss ymm13,[rip+cbFactor]
    vbroadcastss ymm14,[rip+crFactor]
    .set off,0
    .rept 8
        vmovdqa ymm0,[r15+off*W*4]
        vpsrld ymm1,ymm0,8
        vpsrld ymm2,ymm0,16
        vpand ymm0,ymm0,ymm8
        vpand ymm1,ymm1,ymm8
        vpand ymm2,ymm2,ymm8
        vcvtdq2ps ymm0,ymm0
        vcvtdq2ps ymm1,ymm1
        vcvtdq2ps ymm2,ymm2
        vmulps ymm3,ymm0,ymm9
        vfmadd231ps ymm3,ymm1,ymm10
        vfmadd231ps ymm3,ymm2,ymm11
        vsubps ymm4,ymm3,ymm12
        vsubps ymm5,ymm2,ymm3
        vsubps ymm6,ymm0,ymm3
        vmulps ymm5,ymm5,ymm13
        vmulps ymm6,ymm6,ymm14
        vmovaps [r8+off*32],ymm4
        vmovaps [r8+256+off*32],ymm5
        vmovaps [r8+512+off*32],ymm6
        .set off,off+1
    .endr
    xor r13d,r13d
component:
    transform
    .set off,0
    .irp val,ymm0,ymm1,ymm2,ymm3,ymm4,ymm5,ymm6,ymm7
        vmovaps [r8+off],\val
        .set off,off+32
    .endr
    transform
    lea rsi,[rip+coeffs]
    .set off,0
    .irp val,ymm0,ymm1,ymm2,ymm3,ymm4,ymm5,ymm6,ymm7
        vmulps \val,\val,[rip+quant+off]
        vcvtps2dq \val,\val
        vmovdqa [rsi+off],\val
        .set off,off+32
    .endr
    lea r9,[rip+tableDC]
    mov eax,[rsi]
    mov edx,[r14+r13*4]
    mov [r14+r13*4],eax
    xor r12d,r12d
    sub eax,edx
    jz dcZero
    call amplitude
    jmp beginAC
dcZero:
    xor eax,eax
    mov edx,2
    call putBits
beginAC:
    lea r9,[rip+tableAC]
    lea rbp,[rip+order]
    mov r10d,1
    xor r12d,r12d
acNext:
    movzx eax,byte ptr [rbp+r10]
    mov eax,[rsi+rax*4]
    test eax,eax
    jnz acValue
    add r12d,16
    jmp advance
acValue:
    cmp r12d,256
    jb acPack
    mov esi,eax
emitZRL:
    movzx eax,word ptr [r9+240*4]
    movzx edx,word ptr [r9+240*4+2]
    call putBits
    sub r12d,256
    cmp r12d,256
    jae emitZRL
    mov eax,esi
    lea rsi,[rip+coeffs]
acPack:
    call amplitude
    xor r12d,r12d
advance:
    inc r10d
    cmp r10d,64
    jb acNext
    test r12d,r12d
    jz completeBlock
    xor eax,eax
    mov edx,2
    call putBits
completeBlock:
    inc r13d
    add r8,256
    cmp r13d,3
    jb component
    add r15,32
    dec dword ptr [rip+cols]
    jnz eachUnit
    add r15,7*W*4
    dec dword ptr [rip+rows]
    jnz eachRow
    test ecx,ecx
    jz markEnd
    mov edx,8
    sub edx,ecx
    mov eax,255
    bzhi eax,eax,edx
    call putBits
markEnd:
    mov word ptr [rdi],0xd9ff
    add rdi,2
    ret
