# Layers of trunks and branch canopies leave the distant skyline open.
forest:
    mov dword ptr [rip+seed],22796
    mov r12d,54
1:  pushm
    rnd -24.0,48.0
    offset 0
    rnd -36.0,28.3
    offset 32
    movss xmm0,[rsi+48]
    mulss xmm0,xmm0
    scalar comiss,xmm0,11.6
    jb 2f
    rnd -0.125,0.25
    call rz
    rnd 0.57,0.81
    call uniform
    part bark,0x192936,0,0,0,0.551,5.94,0.582
    part bark,0x132431,0,0,0,0.781,4.41,0.726
    .rept 5
        turn ry,2.39
        pushm
        rnd 1.41,2.8
        offset 16
        turn rz,0.82
        part bark,0x182938,0,1,0,0.165,1.94,0.155
        move 0,2.52,0
        turn rz,-0.82
        .rept 6
            turn ry,2.39
            pushm
            rnd -0.56,1.52
            offset 16
            part night,0x0b303b,1,0,0,1.52,0.767,1.33
            part night,0x114451,1.38,0.33,0.14,0.83,0.68,0.86
            part night,0x113243,1.97,0.28,0.1,0.77,0.49,0.69
            part night,0x13525d,1.13,0.54,0.38,0.41,0.47,0.51
            popm
        .endr
        popm
    .endr
2:  popm
    dec r12d
    jnz 1b
    # Framing trunks and hanging strings of tiny leaves
    .irp sign,1,-1
        pushm
        fl xmm0,\sign
        stretch 0
        oval bark,0x283347,5.2,1.8,-4.91,0.78,4.64,0.71,-0.089
        oval bark,0x222339,6.28,2.34,-4.32,0.48,4.57,0.42,-0.28
        oval bark,0x222938,4.04,4.58,-5.17,0.24,2.38,0.27,1.16
        mov r12d,19
3:      pushm
        rnd 2.3,4.7
        offset 0
        rnd 4.72,1.54
        offset 16
        rnd -6.17,2.44
        offset 32
        part night,0x0c374a,0,0,0,1.24,0.75,0.99
        rnd 0.35,1.29
        stretch 16
        .rept 12
            move 0,-0.165,0
            turn ry,2.78
            oval foliage,0x22605d,0.09,0,0,0.103,0.197,0.083,0.675
        .endr
        popm
        dec r12d
        jnz 3b
        popm
    .endr
    ret
dust:
    mov dword ptr [rip+seed],942649
    mov r12d,640
4:  pushm
    rnd -10,20
    offset 0
    rnd -1.3,10
    offset 16
    rnd -13.2,14.3
    offset 32
    rnd 0.4,1.6
    call uniform
    movss xmm0,[rsi+56]
    mul xmm0,13.32
    get xmm1,t
    mul xmm1,0.68
    addss xmm0,xmm1
    call sine
    mul xmm0,0.21
    offset 0
    movss xmm0,[rsi+48]
    mul xmm0,25.2
    get xmm1,t
    mul xmm1,1.63
    addss xmm0,xmm1
    call sine
    movaps xmm6,xmm0
    mul xmm0,0.11
    offset 16
    get xmm0,swarm
    mul xmm0,1.9
    plus xmm0,0.36
    plus xmm6,1.15
    mulss xmm0,xmm6
    fl xmm1,1
    subss xmm1,[rip+storm]
    mulss xmm0,xmm1
    save param1
    test r12d,3
    je 5f
    part spark,0xffc05e,0,0,0,0.018,0.018,0.018
    jmp 6f
5:  part spark,0x62faff,0,0,0,0.013,0.013,0.013
6:  popm
    dec r12d
    jnz 4b
    ret
