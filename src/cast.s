# Both performers are articulated in local coordinates.
.bss
blink: .zero 4
gazeX: .zero 4
gazeY: .zero 4
surprise: .zero 4
tilt: .zero 4
jaw: .zero 4
squash: .zero 4
wing: .zero 4
flyBlink: .zero 4
flap: .zero 4
smile: .zero 4
.text
.macro foot sx
    pushm
    move \sx,-1.039,0.094
    part horn,0xe77328,0,0.034,0,0.101,0.151,0.095
    part horn,0xff9a36,0,-0.035,0.108,0.165,0.104,0.23
    ao 0,-0.015,0.14,0.142
    .irp toe,-0.43,0,0.43
        pushm
        turn ry,\toe
        part horn,0xffa038,0,-0.054,0.235,0.075,0.079,0.193
        popm
    .endr
    popm
.endm
# The two eyes share one tracked gaze. The lids replace the globe at full closure.
.macro eyeSet side
    pushm
    move \side,0.146,0.765
    get xmm0,blink
    scalar comiss,xmm0,0.445
    jb .Llid\@
    stretch 16
    get xmm0,gazeX
    save param1
    get xmm0,gazeY
    save param2
    part eye,0x469b9b,0,0,0,0.249,0.291,0.163
    part ink,0x182135,0,0.019,-0.019,0.26,0.293,0.131
    jmp .Lbrow\@
.Llid\@:
    turn ry,\side
    part down,0xf1d9b0,0,0,0.021,0.243,0.105,0.064
    oval ink,0x291934,-0.110,-0.02,0.076,0.115,0.023,0.021,-0.21
    oval ink,0x291934,0.110,-0.02,0.076,0.115,0.023,0.021,0.21
    part ink,0x291934,0,-0.04,0.080,0.081,0.021,0.02
.Lbrow\@:
    popm
    pushm
    turn ry,\side
    get xmm0,surprise
    mul xmm0,-0.12
    plus xmm0,-0.538
    call rx
    move 0,0,0.918
    get xmm0,tilt
    mul xmm0,\side
    call rz
    part down,0x133451,0,0,0,0.133,0.041,0.032
    popm
.endm
.macro wingSet right
    pushm
    .if \right
        move 0.778,0.035,0.19
        get xmm0,shelter
        mul xmm0,0.181
        offset 16
        get xmm0,shelter
        mul xmm0,0.36
        offset 32
        get xmm0,shelter
        mul xmm0,1.755
        addss xmm0,[rip+wing]
        call rz
        get xmm0,shelter
        mul xmm0,0.93
        plus xmm0,1
        stretch 16
    .else
        move -0.778,0.035,0.19
        fl xmm0,-1
        stretch 0
        get xmm0,wing
        call rz
    .endif
    get xmm0,flight
    mul xmm0,0.53
    plus xmm0,1
    stretch 16
    turn rx,0.21
    turn ry,-0.26
    part down,0x146292,0.109,-0.326,0,0.203,0.414,0.392
    oval down,0x164d88,0.041,-0.513,-0.025,0.158,0.398,0.165,0.11
    oval down,0x1373ae,0.118,-0.482,0.133,0.15,0.367,0.167,0.08
    oval down,0x159bc4,0.16,-0.336,0.246,0.142,0.351,0.16,0.12
    oval down,0x26bdd3,0.162,-0.202,0.269,0.121,0.271,0.154,0.22
    oval down,0x3bc0d5,0.247,-0.264,0.086,0.112,0.286,0.175,0.20
    ao 0.129,-0.306,0.04,0.207
    ao 0.133,-0.555,0.045,0.165
    popm
.endm
bird:
    pushm
    movaps xmm0,[rip+birdPos]
    call translate
    read turnBird
    call ry
    pushm
    get xmm0,flight
    mul xmm0,0.756
    call rx
    foot -0.35
    foot 0.35
    popm
    read rollBird
    call rz
    read nodBird
    call rx
    get xmm0,squash
    offset 16
    get xmm0,squash
    plus xmm0,1
    stretch 16
    get xmm0,squash
    mul xmm0,-0.63
    plus xmm0,1
    stretch 0
    lea rax,[rip+shapes]
    mov rcx,rdi
    sub rcx,rax
    mov rax,rcx
    mov ecx,80
    xor edx,edx
    div ecx
    mov [rip+frameData+144],eax
    part plush,0x1cacc5,0,0,0,1,1,0.885
    ao 0,0,0,0.93
    ao 0,-0.492,0,0.487
    # Tail fan
    pushm
    move 0,-0.54,-0.661
    wave 4.7,1.4,0.092,0.28
    call rx
    part down,0x1c669e,0,0,-0.302,0.211,0.094,0.515
    turn ry,0.4
    part down,0x20a5c6,0,0,-0.302,0.19,0.081,0.449
    turn ry,-0.8
    part down,0x20a5c6,0,0,-0.302,0.19,0.081,0.449
    popm
    # Swept crest
    pushm
    move 0,0.916,0.095
    wave 4,1.3,0.066,-0.45
    call rx
    oval down,0x167ead,0.119,0.082,0.015,0.112,0.265,0.101,-0.81
    oval down,0x21acc9,-0.018,0.139,0.034,0.107,0.281,0.095,0.20
    oval down,0x5cd8de,-0.139,0.079,0.111,0.092,0.244,0.092,0.78
    popm
    eyeSet -0.366
    eyeSet 0.366
    # Upper and hinged lower bill
    pushm
    move 0,-0.067,0.896
    ao 0,0,0,0.108
    part horn,0xffab31,0,0.035,0.043,0.154,0.082,0.162
    part ink,0x471822,0,-0.008,0.036,0.137,0.04,0.134
    get xmm0,jaw
    call rx
    part ink,0x6c2330,0,-0.025,0.059,0.125,0.042,0.128
    part horn,0xfa791d,0,-0.038,0.036,0.131,0.056,0.145
    popm
    wingSet 0
    wingSet 1
    popm
    ret

.macro feeler
    pushm
    move 0.084,0.197,0.079
    get xmm0,shelter
    mul xmm0,-0.41
    plus xmm0,-0.41
    call rz
    part satin,0x582135,0,0.074,0,0.012,0.115,0.012
    move 0,0.175,0
    turn rz,-0.48
    part satin,0x632639,0,0.026,0,0.012,0.053,0.012
    part flame,0xffcc64,0,0.073,0,0.035,0.035,0.035
    popm
.endm
.macro bugside
    feeler
    pushm
    move 0.155,0.011,-0.096
    get xmm0,flap
    call ry
    turn rz,-0.898
    part glass,0x98cfef,0,0.21,0,0.106,0.242,0.032
    part glass,0xdff6ed,0.037,0.206,0.014,0.048,0.235,0.016
    turn rz,-0.83
    part glass,0x8dcfe6,0,0.186,0.018,0.09,0.176,0.028
    popm
    pushm
    move 0.11,0.046,0.241
    turn ry,0.365
    get xmm0,flyBlink
    scalar comiss,xmm0,0.375
    jb .Lclosed\@
    stretch 16
    fl xmm0,-0.02
    save param1
    fl xmm0,0.035
    save param2
    part eye,0x97512d,0,0,0,0.059,0.08,0.041
    jmp .Ldone\@
.Lclosed\@:
    oval ink,0x351627,-0.028,0,0.025,0.038,0.009,0.01,-0.26
    oval ink,0x351627,0.028,0,0.025,0.038,0.009,0.01,0.26
.Ldone\@:
    popm
    # Tiny articulated feet
    pushm
    move 0.102,-0.196,0.04
    turn rz,0.18
    part satin,0x7b332a,0,-0.047,0,0.022,0.078,0.02
    part horn,0x7e3928,0,-0.102,0.02,0.045,0.038,0.059
    popm
    part horn,0xec7720,0.241,-0.087,0.063,0.042,0.086,0.044
.endm
firefly:
    pushm
    movaps xmm0,[rip+flyLight]
    call translate
    read turnFly
    call ry
    read rollFly
    call rz
    read nodFly
    call rx
    part amber,0xffc143,0,0,0,0.282,0.271,0.266
    ao 0,0,0,0.24
    part satin,0x97452b,0,-0.026,-0.136,0.237,0.224,0.222
    part flame,0xffce58,0,-0.039,-0.267,0.19,0.183,0.243
    part satin,0x7d3627,0,-0.038,-0.321,0.185,0.179,0.044
    pushm
    move 0,-0.032,0.263
    get xmm0,smile
    mul xmm0,0.3
    call rz
    part ink,0x4d1329,0.022,-0.007,0,0.028,0.007,0.007
    popm
    pushm
    move 0,-0.032,0.263
    get xmm0,smile
    mul xmm0,-0.3
    call rz
    part ink,0x4d1329,-0.022,-0.007,0,0.028,0.007,0.007
    popm
    bugside
    fl xmm0,-1
    stretch 0
    bugside
    popm
    ret
