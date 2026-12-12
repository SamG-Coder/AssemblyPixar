# GLOW | Win64 host / 24 frames per second
.intel_syntax noprefix
.section .rdata,"dr"
kbin: .asciz "build\\lens.cubin"
kbuild: .asciz "prepare"
kshade: .asciz "trace"
klens: .asciz "focus"
kdown: .asciz "glare"
kfur: .asciz "comb"
kfilm: .asciz "expose"
failMsg: .asciz "CUDA error "
frameMsg: .asciz "frame "
newline: .asciz "\r\n"
.data
.align 8
args: .quad gpu
fstart: .long 0
fend: .long 2880
stride: .long 1
size: .long 1920
spp: .long 4
shutter: .long 1
.bss
.p2align 6
frameData:
cRight: .zero 16
cUp: .zero 16
cBack: .zero 16
cEye: .zero 16
width: .zero 4
height: .zero 4
nShapes: .zero 4
samples: .zero 4
flyLight: .zero 16
storm: .zero 4
flash: .zero 4
swarm: .zero 4
flight: .zero 4
birdPos: .zero 16
nAO: .zero 4
opening: .zero 4
fade: .zero 4
shelter: .zero 4
.zero 112
occluders: .zero 3840
shapes: .zero 80*60000
.p2align 6
pixels: .zero 3840*2160*4
gpu: .quad 0
ctx: .quad 0
module: .quad 0
pb: .quad 0
ps: .quad 0
pl: .quad 0
pd: .quad 0
ph: .quad 0
pf: .quad 0
hOut: .quad 0
hErr: .quad 0
dev: .long 0
written: .long 0
fr: .long 0
t: .long 0
decim: .zero 32
.text
.macro check
    test eax,eax
    jnz cudaError
.endm
.macro loadfn dest, name
    lea rcx,[rip+\dest]
    mov rdx,[rip+module]
    lea r8,[rip+\name]
    call cuModuleGetFunction
    check
.endm
.globl entry
entry:
    sub rsp,120
    mov ecx,-11
    call GetStdHandle
    mov [rip+hOut],rax
    mov ecx,-12
    call GetStdHandle
    mov [rip+hErr],rax
    call GetCommandLineA
    mov rsi,rax
    cmp byte ptr [rsi],34
    jne 1f
    inc rsi
0:  lodsb
    cmp al,34
    je 2f
    test al,al
    jne 0b
    jmp argDone
1:  lodsb
    test al,al
    je argDone
    cmp al,32
    jne 1b
2:  lea rdi,[rip+fstart]
    mov ecx,6
3:  lodsb
    cmp al,32
    je 3b
    test al,al
    je argDone
    xor edx,edx
4:  sub al,'0'
    cmp al,9
    ja 5f
    imul edx,edx,10
    movzx eax,al
    add edx,eax
    lodsb
    jmp 4b
5:  mov [rdi],edx
    add rdi,4
    dec ecx
    jz argDone
    test al,al
    jnz 3b
argDone:
    cmp dword ptr [rip+fstart],9999
    je soundtrack
    mov eax,[rip+size]
    cmp eax,3840
    ja errExit
    test eax,15
    jnz errExit
    test eax,eax
    jz errExit
    mov [rip+width],eax
    imul eax,eax,9
    shr eax,4
    mov [rip+height],eax
    mov eax,[rip+spp]
    test eax,eax
    jz errExit
    mov [rip+samples],eax
    mov eax,[rip+fstart]
    mov [rip+fr],eax
    cmp dword ptr [rip+stride],0
    je errExit
    xor ecx,ecx
    call cuInit
    check
    lea rcx,[rip+dev]
    xor edx,edx
    call cuDeviceGet
    check
    lea rcx,[rip+ctx]
    xor edx,edx
    mov r8d,[rip+dev]
    call cuCtxCreate_v2
    check
    lea rcx,[rip+module]
    lea rdx,[rip+kbin]
    call cuModuleLoad
    check
    loadfn pb,kbuild
    loadfn ps,kshade
    loadfn pl,klens
    loadfn pd,kdown
    loadfn ph,kfur
    loadfn pf,kfilm
    lea rcx,[rip+gpu]
    mov edx,0x3a000000
    call cuMemAlloc_v2
    check
nextFrame:
    mov eax,[rip+fr]
    cmp eax,[rip+fend]
    jae cleanExit
    xor edx,edx
    mov ecx,24
    div ecx
    test edx,edx
    jnz 1f
    lea rdx,[rip+frameMsg]
    mov r8d,6
    mov ebx,[rip+fr]
    call printNum
1:  mov dword ptr [rip+frameData+148],0
    mov eax,[rip+shutter]
    mov [rip+frameData+152],eax
exposureSample:
    cvtsi2ss xmm0,dword ptr [rip+fr]
    cvtsi2ss xmm2,dword ptr [rip+frameData+148]
    cvtsi2ss xmm3,dword ptr [rip+shutter]
    divss xmm2,xmm3
    mov eax,0x3f000000
    movd xmm3,eax
    mulss xmm2,xmm3
    addss xmm0,xmm2
    mov eax,24
    cvtsi2ss xmm1,eax
    divss xmm0,xmm1
    movss [rip+t],xmm0
    call scene
    mov r8d,[rip+nShapes]
    cmp r8d,60000
    ja errExit
    imul r8d,r8d,80
    add r8d,4096
    lea rdx,[rip+frameData]
    mov rcx,[rip+gpu]
    call cuMemcpyHtoD_v2
    check
    mov rcx,[rip+gpu]
    add rcx,0xa00000
    xor edx,edx
    mov r8d,32768
    call cuMemsetD32_v2
    check
    mov rcx,[rip+pb]
    mov edx,[rip+nShapes]
    add edx,255
    shr edx,8
    mov r8d,1
    mov eax,256
    mov r10d,1
    call launch
    mov rcx,[rip+ps]
    call screen
    mov rcx,[rip+ph]
    mov edx,2048
    mov r8d,1
    mov eax,256
    mov r10d,1
    call launch
    mov rcx,[rip+pl]
    call screen
    mov rcx,[rip+pd]
    mov edx,[rip+width]
    add edx,63
    shr edx,6
    mov r8d,[rip+height]
    add r8d,63
    shr r8d,6
    mov eax,16
    mov r10d,16
    call launch
    mov rcx,[rip+pf]
    call screen
    inc dword ptr [rip+frameData+148]
    mov eax,[rip+frameData+148]
    cmp eax,[rip+shutter]
    jb exposureSample
    lea rcx,[rip+pixels]
    mov rdx,[rip+gpu]
    add rdx,0x23000000
    mov ebx,[rip+width]
    imul ebx,[rip+height]
    shl ebx,2
    mov r8d,ebx
    call cuMemcpyDtoH_v2
    check
    lea rsi,[rip+pixels]
    call writeOutput
    mov eax,[rip+stride]
    add [rip+fr],eax
    jmp nextFrame
screen:
    mov edx,[rip+width]
    shr edx,4
    mov r8d,[rip+height]
    add r8d,15
    shr r8d,4
    mov eax,16
    mov r10d,16
launch:
    sub rsp,88
    mov r9d,1
    mov [rsp+32],rax
    mov [rsp+40],r10
    mov qword ptr [rsp+48],1
    mov qword ptr [rsp+56],0
    mov qword ptr [rsp+64],0
    lea rax,[rip+args]
    mov [rsp+72],rax
    mov qword ptr [rsp+80],0
    call cuLaunchKernel
    add rsp,88
    check
    ret
writeOutput:
    sub rsp,40
1:  mov rcx,[rip+hOut]
    mov rdx,rsi
    mov r8d,ebx
    lea r9,[rip+written]
    mov qword ptr [rsp+32],0
    call WriteFile
    test eax,eax
    jz cleanExit
    mov eax,[rip+written]
    test eax,eax
    jz errExit
    add rsi,rax
    sub ebx,eax
    jnz 1b
    add rsp,40
    ret
cudaError:
    mov ebx,eax
    and rsp,-16
    lea rdx,[rip+failMsg]
    mov r8d,11
    call printNum
errExit:
    mov ecx,1
    jmp exitProcess
cleanExit:
    xor ecx,ecx
exitProcess:
    and rsp,-16
    sub rsp,32
    call ExitProcess
printNum:
    sub rsp,40
    mov rcx,[rip+hErr]
    lea r9,[rip+written]
    mov qword ptr [rsp+32],0
    call WriteFile
    mov eax,ebx
    lea rsi,[rip+decim+29]
    mov word ptr [rsi],0x0a0d
    mov ecx,10
    mov r8d,2
1:  xor edx,edx
    div ecx
    add dl,'0'
    dec rsi
    mov [rsi],dl
    inc r8d
    test eax,eax
    jnz 1b
    mov rcx,[rip+hErr]
    mov rdx,rsi
    lea r9,[rip+written]
    mov qword ptr [rsp+32],0
    call WriteFile
    add rsp,40
    ret
.include "src/rig.s"
.include "src/stage.s"
.include "src/score.s"
