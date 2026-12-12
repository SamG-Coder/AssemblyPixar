# Luminous wake follows older positions sampled from the same three flight curves.
.bss
age: .long 0
.balign 16
wakePos: .zero 16
.text
trail:
    mov dword ptr [rip+seed],66991
    mov r12d,63
1:  pushm
    cvtsi2ss xmm0,r12d
    mul xmm0,0.0125
    save age
    .macro past channel,off
        lea rax,[rip+\channel]
        get xmm0,t
        subss xmm0,[rip+age]
        call sample
        save wakePos+\off
    .endm
    past flyX,0
    past flyY,4
    past flyZ,8
    movaps xmm0,[rip+wakePos]
    call translate
    rnd -0.215,0.43
    mulss xmm0,[rip+age]
    offset 0
    rnd -0.34,0.53
    mulss xmm0,[rip+age]
    offset 16
    rnd -0.23,0.4
    mulss xmm0,[rip+age]
    offset 32
    get xmm0,age
    mul xmm0,-1.19
    plus xmm0,1.0
    mulss xmm0,[rip+flyLight+12]
    mul xmm0,0.85
    save param1
    call uniform
    part spark,0xffbb5c,0,0,0,0.014,0.014,0.014
    popm
    dec r12d
    jnz 1b
    ret
swarmFlight:
    get xmm0,swarm
    scalar comiss,xmm0,0.015
    jb doneSwarm
    mov dword ptr [rip+seed],873491
    mov r12d,290
1:  pushm
    rnd -4.4,8.8
    offset 0
    rnd -6.0,6.4
    offset 32
    # Lift in waves. Offset the central group to avoid the two faces.
    rnd 0,10
    movaps xmm6,xmm0
    get xmm7,t
    plus xmm7,-85.9
    mul xmm7,0.437
    subss xmm7,xmm6
    movaps xmm0,xmm7
    call sine
    mul xmm0,1.09
    offset 0
    rnd 0.67,1.08
    mulss xmm0,xmm7
    offset 16
    movss xmm0,[rsi+48]
    mulss xmm0,xmm0
    scalar comiss,xmm0,3.97
    ja 2f
    move 0,0,-1.16
2:  movss xmm0,[rsi+52]
    scalar comiss,xmm0,0.1
    jb 3f
    mul xmm0,4.32
    get xmm1,t
    mul xmm1,1.37
    addss xmm0,xmm1
    call sine
    mul xmm0,0.64
    plus xmm0,1.16
    mulss xmm0,[rip+swarm]
    save param1
    mul xmm0,0.64
    plus xmm0,0.54
    call uniform
    part spark,0xffbc41,0,0,0,0.024,0.029,0.024
    test r12d,7
    jne 3f
    wave 31.5,0.6,0.47
    call rx
    oval glass,0xfebc69,0.039,0.023,0,0.02,0.045,0.011,-0.77
    oval glass,0xfebc69,-0.039,0.023,0,0.02,0.045,0.011,0.77
3:  popm
    dec r12d
    jnz 1b
doneSwarm:
    ret
# A spattering of ballistic drops bouncing off the moss
splashes:
    get xmm0,storm
    scalar comiss,xmm0,0.08
    jb rainEnd
    mov r12d,270
    mov dword ptr [rip+seed],1788
1:  pushm
    rnd -3.61,7.22
    offset 0
    rnd -2.64,4.08
    offset 32
    call root
    call rand01
    get xmm1,t
    mul xmm1,2.66
    addss xmm0,xmm1
    roundss xmm1,xmm0,1
    subss xmm0,xmm1
    movaps xmm6,xmm0
    fl xmm1,1
    subss xmm1,xmm0
    mulss xmm0,xmm1
    mul xmm0,0.82
    offset 16
    rnd -0.19,0.52
    mulss xmm0,xmm6
    offset 0
    get xmm0,storm
    call uniform
    turn rz,-0.39
    part glass,0x87b7cc,0,0,0,0.007,0.014,0.008
    popm
    dec r12d
    jnz 1b
rainEnd:
    ret
