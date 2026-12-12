# GLOW | Original score, effects and stereo mastering. 48 kHz.
# Notes are accumulated into two floating-point channels, then sent through
# a stereo delay network. All offsets in the cue sheet are milliseconds.
.set NS,5760000
.bss
.p2align 6
wavetab: .zero 65536
reedtab: .zero 65536
midi: .zero 512
songL: .zero NS*4
songR: .zero NS*4
pcm: .zero NS*4
oscSeed: .zero 4
noiseL: .zero 4
noiseR: .zero 4
noiseLow: .zero 4
noteLen: .zero 4
noiseAmt: .zero 4
timeEnv: .zero 4
.text
soundtrack:
    call synthesize
    lea rsi,[rip+pcm]
    mov ebx,NS*4
    call writeOutput
    jmp cleanExit
synthesize:
    lea rdi,[rip+wavetab]
    xor ecx,ecx
1:  cvtsi2ss xmm0,ecx
    mul xmm0,0.00038349519697
    movaps xmm7,xmm0
    call sine
    movss [rdi+rcx*4],xmm0
    movaps xmm6,xmm0
    .macro harmonic harm,amp
      movaps xmm0,xmm7
      mul xmm0,\harm
      call sine
      mul xmm0,\amp
      addss xmm6,xmm0
    .endm
    harmonic 2,0.39
    harmonic 3,0.29
    harmonic 4,0.163
    harmonic 5,0.118
    harmonic 6,0.08
    harmonic 7,0.051
    harmonic 9,0.038
    harmonic 11,0.025
    harmonic 13,0.016
    movss [rdi+65536+rcx*4],xmm6
    inc ecx
    cmp ecx,16384
    jb 1b
    lea rdi,[rip+midi]
    xor ecx,ecx
    fl xmm0,731558.875
2:  cvtss2si eax,xmm0
    mov [rdi+rcx*4],eax
    mul xmm0,1.05946309436
    inc ecx
    cmp ecx,128
    jb 2b
    lea r15,[rip+cues]
cue:
    mov eax,[r15]
    cmp eax,NS
    jae tails
    lea rdi,[rip+songL]
    lea rsi,[rip+songR]
    lea rdi,[rdi+rax*4]
    lea rsi,[rsi+rax*4]
    mov ecx,NS
    sub ecx,eax
    cmp ecx,[r15+4]
    cmova ecx,[r15+4]
    mov [rip+noteLen],ecx
    lea rdx,[rip+midi]
    mov eax,[r15+8]
    mov r9d,[rdx+rax*4]
    mov r14d,[r15+16]
    # Equal sum pan, with a little separation within the sustained instruments
    cvtsi2ss xmm12,dword ptr [r15+12]
    mul xmm12,0.001
    cvtsi2ss xmm13,dword ptr [r15+20]
    mul xmm13,0.01
    fl xmm14,1
    subss xmm14,xmm13
    mulss xmm14,xmm12
    plus xmm13,1
    mulss xmm13,xmm12
    cvtsi2ss xmm0,ecx
    fl xmm11,1.0
    divss xmm11,xmm0
    lea rbx,[rip+wavetab]
    xor r8d,r8d
    xor r10d,r10d
    xor r12d,r12d
    xor ebp,ebp
    mov eax,r9d
    shr eax,9
    lea r11d,[r9+rax]
    mov r13d,r9d
    sub r13d,eax
    pxor xmm9,xmm9
    pxor xmm8,xmm8
    cmp r14d,1
    je strings
    cmp r14d,2
    je flute
    cmp r14d,3
    je effect
    cmp r14d,4
    je birdsong
    cmp r14d,5
    je effect
    cmp r14d,6
    je effect
    # Struck celesta. Bell partials are slightly inharmonic.
    mov eax,r9d
    shr eax,7
    lea r11d,[rax+r9*4]
    mov r13d,r9d
    shr r13d,10
    add r13d,r9d
.macro sineRead out,phase,bias=0
    mov eax,\phase
    shr eax,18
    movss \out,[rbx+rax*4+\bias]
.endm
.macro envSteps
    cvtsi2ss xmm1,ebp
    mulss xmm1,xmm11
    fl xmm2,1
    subss xmm2,xmm1
.endm
.macro attack samples
    cvtsi2ss xmm3,ebp
    mul xmm3,\samples
    scalar minss,xmm3,1
    mulss xmm2,xmm3
.endm
.macro writeNote label
    movaps xmm0,xmm5
    vfmadd213ss xmm0,xmm14,[rdi+rbp*4]
    movss [rdi+rbp*4],xmm0
    vfmadd213ss xmm5,xmm13,[rsi+rbp*4]
    movss [rsi+rbp*4],xmm5
    inc ebp
    cmp ebp,ecx
    jb \label
    jmp more
.endm
keys:
    envSteps
    sineRead xmm5,r8d
    sineRead xmm6,r12d
    sineRead xmm4,r10d
    mul xmm6,0.35
    addss xmm5,xmm6
    mov eax,r8d
    add eax,r8d
    shr eax,18
    movss xmm6,[rbx+rax*4]
    mul xmm6,0.291
    mul xmm4,0.247
    addss xmm4,xmm6
    mulss xmm4,xmm2
    mulss xmm4,xmm2
    mulss xmm4,xmm2
    addss xmm5,xmm4
    mulss xmm2,xmm2
    mulss xmm2,xmm2
    attack 0.0038
    mulss xmm5,xmm2
    add r8d,r9d
    add r10d,r11d
    add r12d,r13d
    writeNote keys
strings:
    # Three bowed oscillators with a small pitch drift
    lea rbx,[rip+reedtab]
    mov r8d,r9d
    imul r10d,r9d,827
    imul r12d,r9d,1499
    mov eax,r9d
    shr eax,8
    add r11d,eax
    sub r13d,eax
stringsLoop:
    envSteps
    sineRead xmm5,r8d
    sineRead xmm6,r10d
    sineRead xmm4,r12d
    addss xmm4,xmm6
    mul xmm4,0.73
    addss xmm5,xmm4
    movaps xmm3,xmm1
    mul xmm3,4.35
    scalar minss,xmm3,1
    mul xmm2,3.1
    scalar minss,xmm2,1
    mulss xmm2,xmm3
    mulss xmm5,xmm2
    add r8d,r9d
    add r10d,r11d
    add r12d,r13d
    writeNote stringsLoop
flute:
    # Breath and vibrato
    envSteps
    sineRead xmm5,r8d
    lea eax,[r8+r8*2]
    shr eax,18
    movss xmm6,[rbx+rax*4]
    mul xmm6,0.157
    addss xmm5,xmm6
    sineRead xmm4,r10d
    mul xmm4,0.31
    addss xmm5,xmm4
    movaps xmm3,xmm1
    mul xmm3,10.1
    scalar minss,xmm3,1
    mul xmm2,2.54
    scalar minss,xmm2,1
    mulss xmm2,xmm3
    mulss xmm5,xmm2
    sineRead xmm6,r12d
    cvtsi2ss xmm4,r9d
    mul xmm4,0.0032
    mulss xmm4,xmm6
    cvtss2si eax,xmm4
    add r8d,eax
    add r8d,r9d
    add r10d,r11d
    add r12d,471816
    writeNote flute
birdsong:
    envSteps
    sineRead xmm5,r8d
    movaps xmm3,xmm1
    mulss xmm3,xmm2
    mul xmm3,4
    mulss xmm5,xmm3
    mulss xmm5,xmm3
    cvtsi2ss xmm4,r9d
    mul xmm3,0.33
    plus xmm3,0.65
    mulss xmm4,xmm3
    cvtss2si eax,xmm4
    add r8d,eax
    writeNote birdsong
effect:
    # Wind, footsteps and rolling thunder. Two poles of filtered noise.
    envSteps
    imul eax,[rip+oscSeed],1664525
    add eax,1013904223
    mov [rip+oscSeed],eax
    cvtsi2ss xmm5,eax
    mul xmm5,4.656613e-10
    subss xmm5,xmm8
    cmp r14d,5
    je roll
    cmp r14d,6
    je patter
    mul xmm5,0.051
    addss xmm8,xmm5
    movaps xmm5,xmm8
    subss xmm5,xmm9
    mul xmm5,0.138
    addss xmm9,xmm5
    movaps xmm5,xmm9
    mul xmm5,4.31
    mulss xmm2,xmm2
    attack 0.00038
    jmp mixFx
roll:
    mul xmm5,0.013
    addss xmm8,xmm5
    movaps xmm5,xmm8
    subss xmm5,xmm9
    mul xmm5,0.0086
    addss xmm9,xmm5
    movaps xmm5,xmm9
    mul xmm5,13.1
    mulss xmm2,xmm2
    attack 0.00032
    jmp mixFx
patter:
    mul xmm5,0.42
    addss xmm8,xmm5
    movaps xmm5,xmm8
    subss xmm5,xmm9
    mul xmm5,0.12
    addss xmm9,xmm5
    movaps xmm5,xmm8
    subss xmm5,xmm9
    mul xmm2,4.17
    scalar minss,xmm2,1
    attack 0.0000049
mixFx:
    mulss xmm5,xmm2
    writeNote effect
more:
    add r15,24
    jmp cue
tails:
    # Cross-fed echoes. Side taps keep the chamber diffuse.
    lea rdi,[rip+songL]
    lea rsi,[rip+songR]
    lea rdx,[rip+pcm]
    xor ecx,ecx
    pxor xmm8,xmm8
    pxor xmm9,xmm9
1:  movss xmm0,[rdi+rcx*4]
    movss xmm1,[rsi+rcx*4]
    cmp ecx,20200
    jb 2f
    movss xmm2,[rsi+rcx*4-4*10921]
    movss xmm3,[rdi+rcx*4-4*13917]
    mul xmm2,0.28
    mul xmm3,0.28
    movss xmm4,[rdi+rcx*4-4*19933]
    movss xmm5,[rsi+rcx*4-4*18913]
    mul xmm4,0.173
    mul xmm5,0.173
    addss xmm2,xmm4
    addss xmm3,xmm5
    movss xmm4,[rsi+rcx*4-4*3801]
    movss xmm5,[rdi+rcx*4-4*4967]
    mul xmm4,0.122
    mul xmm5,0.122
    addss xmm2,xmm4
    addss xmm3,xmm5
    subss xmm2,xmm8
    subss xmm3,xmm9
    mul xmm2,0.503
    mul xmm3,0.503
    addss xmm8,xmm2
    addss xmm9,xmm3
    addss xmm0,xmm8
    addss xmm1,xmm9
    movss [rdi+rcx*4],xmm0
    movss [rsi+rcx*4],xmm1
2:  mov eax,NS
    sub eax,ecx
    cvtsi2ss xmm3,eax
    mul xmm3,0.0000063
    scalar minss,xmm3,1
    .macro master reg,off
        mul \reg,2.06
        movaps xmm4,\reg
        mulss xmm4,xmm4
        plus xmm4,1
        sqrtss xmm4,xmm4
        divss \reg,xmm4
        mulss \reg,xmm3
        mul \reg,31000
        cvtss2si eax,\reg
        mov word ptr [rdx+rcx*4+\off],ax
    .endm
    master xmm0,0
    master xmm1,2
    inc ecx
    cmp ecx,NS
    jb 1b
    ret
.include "src/music.s"
