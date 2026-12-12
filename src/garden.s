# The clearing is an ellipsoid. Root each plant on its actual surface.
.text
root:
    movss xmm0,[rsi+48]
    mul xmm0,0.083333333
    mulss xmm0,xmm0
    movss xmm1,[rsi+56]
    mul xmm1,0.1
    vfmadd231ss xmm0,xmm1,xmm1
    fl xmm1,1
    subss xmm1,xmm0
    sqrtss xmm1,xmm1
    mul xmm1,10
    plus xmm1,-10.012
    movss [rsi+52],xmm1
    ret
# Bend in the wind increases with rain. Phase follows the plant's position.
sway:
    get xmm0,t
    mul xmm0,2.78
    movss xmm1,[rsi+48]
    mul xmm1,1.97
    addss xmm0,xmm1
    addss xmm0,[rsi+56]
    call sine
    get xmm1,storm
    mul xmm1,0.125
    plus xmm1,0.054
    mulss xmm0,xmm1
    get xmm1,storm
    mul xmm1,0.175
    subss xmm0,xmm1
    call rz
    ret
.macro plant func,x,z,sz,tilt=0
    pushm
    move \x,0,\z
    call root
    turn rz,\tilt
    fl xmm0,\sz
    call uniform
    call \func
    popm
.endm
# Blue starflowers and yellow stamens.
.macro blossom name,colour,core
\name:
    call sway
    part foliage,0x387456,0,0.365,0,0.019,0.425,0.019
    oval foliage,0x74baa0,0.099,0.334,0,0.065,0.158,0.041,-0.86
    oval foliage,0x338e89,-0.076,0.21,0,0.067,0.137,0.039,0.74
    move 0,0.755,0
    turn rx,-0.64
    part pollen,\core,0,0,0,0.095,0.095,0.079
    .rept 8
        turn rz,0.785398
        oval petal,\colour,0,0.151,-0.034,0.077,0.148,0.046,0.12
        part horn,0xff9d23,0,0.058,0.057,0.021,0.021,0.027
    .endr
    ret
.endm
blossom bells,0x80adff,0xffb22b
blossom daisy,0xffecbf,0xffa92d
blossom rosy,0xff89aa,0xffc53e
amanita:
    part down,0xf6c090,0,0.324,0,0.137,0.399,0.137
    part petal,0xfedebe,0,0.536,0,0.187,0.056,0.187
    part cap,0xeb4c39,0,0.792,0,0.513,0.316,0.513
    part petal,0xffc98d,0,0.683,0,0.5,0.17,0.50
    ret
fern:
    call sway
    turn rx,-0.15
    .rept 9
        part foliage,0x397664,0,0.056,0,0.015,0.079,0.014
        pushm
        turn rz,-0.967
        part foliage,0x318572,0,0.169,0,0.056,0.181,0.026
        turn rz,1.934
        part foliage,0x57ab82,0,0.169,0,0.056,0.181,0.026
        popm
        move 0,0.116,0
        turn rz,-0.089
        turn rx,0.061
        fl xmm0,0.941
        stretch 0
    .endr
    part foliage,0x6bb580,0,0.103,0,0.07,0.165,0.041
    ret
bush:
    call sway
    .rept 12
        turn ry,2.39996
        pushm
        rnd 0.24,1.025
        call rz
        rnd 0.47,0.77
        stretch 16
        part foliage,0x267974,0,0.47,0,0.17,0.56,0.091
        part foliage,0x64a871,0,0.46,0.083,0.009,0.465,0.012
        popm
    .endr
    ret
lanterns:
    call sway
    part foliage,0x27745a,0,0.746,0,0.014,0.794,0.014
    move 0,1.04,0
    .rept 6
        turn ry,2.39
        pushm
        turn rz,-0.74
        part petal,0xff9351,0,0.11,0,0.082,0.139,0.051
        part spark,0xffad3b,0,0.173,0,0.062,0.077,0.066
        popm
        move 0,0.083,0
        fl xmm0,0.89
        call uniform
    .endr
    ret
# A raised bed of foliage behind the action.
garden:
    part moss,0x33684d,0,-10.0,0,12,10,10
    mov dword ptr [rip+seed],11431
    fl xmm0,0.19
    addss xmm0,[rip+swarm]
    save param1
    plant bush,-2.73,-0.21,1.13
    plant bush,2.66,0.0,1.11
    plant fern,-2.45,-0.37,1.53,0.66
    plant fern,2.91,-0.44,1.39,-0.29
    plant fern,-1.74,-1.12,0.96,0.74
    plant fern,1.55,-1.18,1.34,-0.19
    plant amanita,2.38,0.34,0.96,-0.16
    plant amanita,2.05,0.52,0.54,0.14
    plant amanita,-2.83,0.47,1.29,0.14
    plant amanita,-2.18,0.68,0.54,-0.17
    plant bells,-1.92,0.33,0.65,-0.16
    plant bells,1.86,0.03,0.66,-0.18
    plant rosy,2.98,-0.87,1.65,-0.28
    plant rosy,-3.46,-0.75,1.64,0.32
    plant daisy,-2.27,-0.19,1.14,0.28
    plant daisy,2.66,-0.16,1.14,-0.06
    plant lanterns,-2.83,-1.67,1.45,0.12
    plant lanterns,3.31,-1.32,1.51,-0.16
    plant bush,2.81,1.48,0.94
    plant bush,-2.31,1.42,1.26
    plant bush,-1.30,2.26,0.83
    plant bush,0.24,2.55,0.67
    plant bush,1.93,2.13,0.61
    plant daisy,1.82,1.68,0.51,-0.27
    plant rosy,-1.59,1.84,0.74,0.39
    plant bells,0.62,2.35,0.55,0.22
    plant fern,-2.05,1.5,1.00,0.55
    mov r12d,110
1:  pushm
    rnd -7.2,14.4
    offset 0
    rnd -6.8,4.95
    offset 32
    call root
    rnd 0.71,1.76
    call uniform
    call bush
    mov eax,r12d
    and eax,3
    je 2f
    cmp eax,1
    je 3f
    cmp eax,2
    je 4f
    call fern
    jmp 5f
2:  call lanterns
    jmp 5f
3:  call bells
    jmp 5f
4:  call daisy
5:  popm
    dec r12d
    jnz 1b
    # The central moss carpet, interspersed with grass and pollen
    mov r12d,9700
6:  pushm
    rnd -4.3,8.6
    offset 0
    rnd -3.7,6.48
    offset 32
    call root
    rnd 0.31,1.14
    call uniform
    rnd -0.76,1.52
    call rz
    test r12d,15
    jne 7f
    part foliage,0x97be57,0,0.044,0,0.02,0.092,0.018
    oval foliage,0x36937d,0.038,0.047,0,0.026,0.114,0.024,-0.56
    test r12d,63
    jne 8f
    part pollen,0xffbe49,0,0.117,0,0.027,0.026,0.028
    jmp 8f
7:  test r12d,1
    jz 9f
    part foliage,0x558a59,0,0.01,0,0.037,0.073,0.031
    jmp 8f
9:  part foliage,0x3e8455,0,0.027,0,0.021,0.082,0.023
8:  popm
    dec r12d
    jnz 6b
    call forest
    call dust
    ret
.include "src/forest.s"
