# Column-major affine transforms, 3 columns and a translation.
.bss
.p2align 6
stack3: .zero 8192
scratch: .zero 16
param1: .zero 4
param2: .zero 4
seed: .zero 4
.section .rdata,"dr"
.p2align 4
unit:
.float 1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,0
.text
.macro scalar op, reg, a
    .pushsection .rdata,"dr"
    .p2align 2
.Ls\@: .float \a
    .popsection
    \op \reg,dword ptr [rip+.Ls\@]
.endm
.macro fl reg,a
    scalar movss,\reg,\a
.endm
.macro mul reg,a
    scalar mulss,\reg,\a
.endm
.macro plus reg,a
    scalar addss,\reg,\a
.endm
.macro get reg,who
    movss \reg,dword ptr [rip+\who]
.endm
.macro save who,reg=xmm0
    movss dword ptr [rip+\who],\reg
.endm
.macro vec reg,a,b,c,d=0
    .pushsection .rdata,"dr"
    .p2align 4
.Lv\@: .float \a,\b,\c,\d
    .popsection
    movaps \reg,[rip+.Lv\@]
.endm
.macro pushm
    .irp off,0,16,32,48
      movaps xmm5,[rsi+\off]
      movaps [rsi+64+\off],xmm5
    .endr
    add rsi,64
.endm
.macro popm
    sub rsi,64
.endm
identity:
    .irp off,0,16,32,48
      movaps xmm5,[rip+unit+\off]
      movaps [rsi+\off],xmm5
    .endr
    ret
# xmm0 point -> xmm1 world
point:
    vpermilps xmm1,xmm0,0
    mulps xmm1,[rsi]
    vpermilps xmm2,xmm0,85
    vfmadd231ps xmm1,xmm2,[rsi+16]
    vpermilps xmm2,xmm0,170
    vfmadd231ps xmm1,xmm2,[rsi+32]
    addps xmm1,[rsi+48]
    ret
translate:
    call point
    movaps [rsi+48],xmm1
    ret
.macro move x,y,z
    vec xmm0,\x,\y,\z
    call translate
.endm
.macro offset axis
    shufps xmm0,xmm0,0
    mulps xmm0,[rsi+\axis]
    addps xmm0,[rsi+48]
    movaps [rsi+48],xmm0
.endm
.macro stretch axis
    shufps xmm0,xmm0,0
    mulps xmm0,[rsi+\axis]
    movaps [rsi+\axis],xmm0
.endm
uniform:
    shufps xmm0,xmm0,0
    .irp off,0,16,32
        movaps xmm1,[rsi+\off]
        mulps xmm1,xmm0
        movaps [rsi+\off],xmm1
    .endr
    ret
sine:
    save scratch
    fld dword ptr [rip+scratch]
    fsin
    fstp dword ptr [rip+scratch]
    get xmm0,scratch
    ret
.macro rotate name,a,b
\name:
    save scratch
    fld dword ptr [rip+scratch]
    fsincos
    fstp dword ptr [rip+scratch]
    fstp dword ptr [rip+scratch+4]
    vbroadcastss xmm0,[rip+scratch]
    vbroadcastss xmm1,[rip+scratch+4]
    movaps xmm2,[rsi+\a]
    movaps xmm3,[rsi+\b]
    movaps xmm4,xmm2
    mulps xmm4,xmm0
    vfmadd231ps xmm4,xmm1,xmm3
    mulps xmm3,xmm0
    vfnmadd231ps xmm3,xmm1,xmm2
    movaps [rsi+\a],xmm4
    movaps [rsi+\b],xmm3
    ret
.endm
rotate rx,16,32
rotate ry,32,0
rotate rz,0,16
.macro turn axis,a
    fl xmm0,\a
    call \axis
.endm
# Store world-space basis vectors, a material, a pigment and two controls.
emit:
    call point
    movaps [rdi],xmm1
    vpermilps xmm1,xmm3,0
    mulps xmm1,[rsi]
    movaps [rdi+16],xmm1
    vpermilps xmm1,xmm3,85
    mulps xmm1,[rsi+16]
    movaps [rdi+32],xmm1
    vpermilps xmm1,xmm3,170
    mulps xmm1,[rsi+32]
    movaps [rdi+48],xmm1
    mov [rdi+64],eax
    mov [rdi+68],edx
    mov rax,[rip+param1]
    mov [rdi+72],rax
    add rdi,80
    ret
.macro part mat,col,x,y,z,sx,sy,sz
    vec xmm0,\x,\y,\z
    vec xmm3,\sx,\sy,\sz
    mov eax,\mat
    mov edx,\col
    call emit
.endm
.macro oval mat,col,x,y,z,sx,sy,sz,tilt
    pushm
    move \x,\y,\z
    turn rz,\tilt
    part \mat,\col,0,0,0,\sx,\sy,\sz
    popm
.endm
.macro ao x,y,z,r
    vec xmm0,\x,\y,\z
    call point
    movaps [rbx],xmm1
    fl xmm0,\r
    movss [rbx+12],xmm0
    add rbx,16
.endm
# Repeatable LCG with mantissa conversion
rand01:
    imul eax,[rip+seed],1664525
    add eax,1013904223
    mov [rip+seed],eax
    shr eax,9
    or eax,0x3f800000
    movd xmm0,eax
    plus xmm0,-1.0
    ret
.macro rnd lo,span
    call rand01
    mul xmm0,\span
    plus xmm0,\lo
.endm
.macro wave freq,phase,amp,base=0
    get xmm0,t
    mul xmm0,\freq
    plus xmm0,\phase
    call sine
    mul xmm0,\amp
    plus xmm0,\base
.endm
# Animation channels are cubic Hermite splines. Key tangents are in units per second.
.macro track name
    .pushsection .rdata,"dr"
    .p2align 2
\name:
.endm
.macro key sec,v,slope=0
    .float \sec,\v,\slope
.endm
.macro endtrack
    .float 100000,0,0
    .popsection
.endm
.macro read name
    lea rax,[rip+\name]
    get xmm0,t
    call sample
.endm
sample:
    comiss xmm0,[rax]
    jbe .held
1:  comiss xmm0,[rax+12]
    jb 2f
    add rax,12
    jmp 1b
2:  fl xmm1,99999
    comiss xmm1,[rax+12]
    jbe .held
    movss xmm1,[rax+12]
    subss xmm1,[rax]
    subss xmm0,[rax]
    divss xmm0,xmm1
    movaps xmm2,xmm0
    mulss xmm2,xmm0
    fl xmm3,-2
    mulss xmm3,xmm0
    plus xmm3,3
    mulss xmm3,xmm2
    movss xmm4,[rax+16]
    subss xmm4,[rax+4]
    mulss xmm4,xmm3
    addss xmm4,[rax+4]
    movaps xmm5,xmm0
    plus xmm5,-1
    mulss xmm1,xmm0
    mulss xmm1,xmm5
    mulss xmm5,[rax+8]
    vfmadd231ss xmm5,xmm0,[rax+20]
    vfmadd213ss xmm1,xmm5,xmm4
    movaps xmm0,xmm1
    ret
.held:
    movss xmm0,[rax+4]
    ret
# Camera axis conventions: +Z is toward us and +Y is up.
.macro lens x,y,z,d,yaw,pitch,span,ap
    .float \x,\y,\z,\d,\yaw,\pitch,\span,\ap
.endm
.macro shot endtime
    .float \endtime
.endm
camera:
    lea rax,[rip+shots]
    get xmm0,t
    pxor xmm1,xmm1
1:  comiss xmm0,[rax]
    jb 2f
    movss xmm1,[rax]
    add rax,68
    jmp 1b
2:  subss xmm0,xmm1
    movss xmm2,[rax]
    subss xmm2,xmm1
    divss xmm0,xmm2
    shufps xmm0,xmm0,0
    movups xmm8,[rax+4]
    movups xmm9,[rax+20]
    movups xmm1,[rax+36]
    movups xmm2,[rax+52]
    subps xmm1,xmm8
    subps xmm2,xmm9
    vfmadd231ps xmm8,xmm0,xmm1
    vfmadd231ps xmm9,xmm0,xmm2
    call identity
    movaps xmm0,xmm9
    call ry
    vpermilps xmm0,xmm9,85
    mul xmm0,-1
    call rx
    movaps xmm0,xmm8
    movaps [rsi+48],xmm0
    vpermilps xmm0,xmm8,255
    offset 32
    .irp off,0,16,32,48
        movaps xmm0,[rsi+\off]
        movaps [rip+frameData+\off],xmm0
    .endr
    cvtsi2ss xmm0,dword ptr [rip+width]
    vpermilps xmm1,xmm9,170
    divss xmm0,xmm1
    vpermilps xmm1,xmm8,255
    mulss xmm0,xmm1
    save cRight+12
    save cBack+12,xmm1
    get xmm0,t
    save cUp+12
    vpermilps xmm0,xmm9,255
    cvtsi2ss xmm1,dword ptr [rip+width]
    mulss xmm0,xmm1
    save cEye+12
    call identity
    ret
