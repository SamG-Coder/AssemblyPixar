# Material indices
.set satin,0
.set plush,1
.set down,2
.set eye,3
.set horn,4
.set foliage,5
.set moss,6
.set pearl,7
.set amber,8
.set spark,9
.set cap,10
.set petal,11
.set night,12
.set glass,13
.set tuft,14
.set bark,15
.set ink,16
.set pollen,17
.set flame,18
.section .rdata,"dr"
shots:
.include "src/shots.s"
.text
scene:
    lea rsi,[rip+stack3]
    lea rdi,[rip+shapes]
    lea rbx,[rip+occluders]
    call camera
    fl xmm0,1
    save fade
    vec xmm0,1.19,1.53,0.45,1.0
    movaps [rip+flyLight],xmm0
    call actions
    call bird
    call firefly
    call garden
    call trail
    call swarmFlight
    call splashes
    lea rax,[rip+shapes]
    sub rdi,rax
    mov rax,rdi
    xor edx,edx
    mov ecx,80
    div ecx
    mov [rip+nShapes],eax
    lea rax,[rip+occluders]
    sub rbx,rax
    shr ebx,4
    mov [rip+nAO],ebx
    ret
.include "src/cast.s"
.include "src/garden.s"

.include "src/actions.s"


.include "src/effects.s"
