# GLOW | Standalone AVI writer. No C runtime, media APIs, codec or DLL
# dependencies beyond the Win32 file operations.
.intel_syntax noprefix
.set W,1920
.set H,1080
.set FBYTES,W*H*4
.set AUDIO,8000
.ifndef FRAMES
.set FRAMES,2880
.endif
.section .rdata,"dr"
rawName: .asciz "build\\frames.rgba"
sndName: .asciz "build\\score.pcm"
.if FRAMES==2880
movieName: .asciz "Glow.avi"
.else
movieName: .asciz "build\\sample.avi"
.endif
.data
.p2align 3
avi:
    .ascii "RIFF"
riffSize: .long 0
    .ascii "AVI LIST"
    .long movieList-headerList
headerList:
    .ascii "hdrlavih"
    .long 56
    .long 41667,48000000,0,0x110,FRAMES,0,2,FBYTES,W,H,0,0,0,0
    .ascii "LIST"
    .long audioList-visual
visual:
    .ascii "strlstrh"
    .long 56
    .ascii "vidsMJPG"
    .long 0,0,0,1,24,0,FRAMES,FBYTES,-1,0
    .short 0,0,W,H
    .ascii "strf"
    .long 40,40,W,H
    .short 1,24
    .ascii "MJPG"
    .long W*H*3,0,0,0,0
audioList:
    .ascii "LIST"
    .long movieList-audioFmt
audioFmt:
    .ascii "strlstrh"
    .long 56
    .ascii "auds"
    .long 0,0,0,0,4,192000,0,FRAMES*2000,AUDIO,-1,4,0,0
    .ascii "strf"
    .long 16
    .short 1,2
    .long 48000,192000
    .short 4,16
movieList:
    .ascii "LIST"
movieSize: .long 4
    .ascii "movi"
headerEnd:
.set HEADER,headerEnd-avi
videoID: .ascii "00dc"
soundID: .ascii "01wb"
idx:
    .ascii "idx1"
    .long 32*FRAMES
indexBody: .zero 32*FRAMES
.bss
fileV: .quad 0
fileA: .quad 0
fileOut: .quad 0
ioBytes: .long 0
seq: .long 0
jpegBytes: .long 0
.p2align 6
rgba: .zero FBYTES
packet: .zero FBYTES*3
.text
.macro openFile file,handle,mode,action
    lea rcx,[rip+\file]
    mov edx,\mode
    mov r8d,1
    xor r9d,r9d
    mov qword ptr [rsp+32],\action
    mov qword ptr [rsp+40],0x08000080
    mov qword ptr [rsp+48],0
    call CreateFileA
    cmp rax,-1
    je error
    mov [rip+\handle],rax
.endm
.macro transfer api,handle
    mov rcx,[rip+\handle]
    lea r9,[rip+ioBytes]
    mov [rsp+56],r8d
    mov qword ptr [rsp+32],0
    call \api
    test eax,eax
    jz error
    mov eax,[rsp+56]
    cmp [rip+ioBytes],eax
    jne error
.endm
.globl entry
entry:
    sub rsp,88
    openFile rawName,fileV,0x80000000,3
    openFile sndName,fileA,0x80000000,3
    openFile movieName,fileOut,0x40000000,2
    lea rdx,[rip+avi]
    mov r8d,offset HEADER
    transfer WriteFile,fileOut
    call initJPEG
next:
    lea rdx,[rip+rgba]
    mov r8d,FBYTES
    transfer ReadFile,fileV
    call jpeg
    vzeroupper
    # Keyframe followed by exactly 2000 stereo sample frames.
    lea rdx,[rip+packet]
    sub rdi,rdx
    sub edi,8
    mov [rip+jpegBytes],edi
    mov eax,[rip+videoID]
    mov [rdx],eax
    mov [rdx+4],edi
    lea rsi,[rip+indexBody]
    mov ecx,[rip+seq]
    shl ecx,5
    add rsi,rcx
    mov [rsi],eax
    mov dword ptr [rsi+4],16
    mov ecx,[rip+movieSize]
    mov [rsi+8],ecx
    mov [rsi+12],edi
    mov byte ptr [rdx+rdi+8],0
    add edi,9
    and edi,-2
    add ecx,edi
    mov eax,[rip+soundID]
    mov [rdx+rdi],eax
    mov dword ptr [rdx+rdi+4],AUDIO
    mov [rsi+16],eax
    mov dword ptr [rsi+20],16
    mov [rsi+24],ecx
    mov dword ptr [rsi+28],AUDIO
    add ecx,AUDIO+8
    jc error
    mov [rip+movieSize],ecx
    lea rdx,[rdx+rdi+8]
    mov r8d,AUDIO
    transfer ReadFile,fileA
    lea rdx,[rip+packet]
    lea r8d,[rdi+8+AUDIO]
    transfer WriteFile,fileOut
    inc dword ptr [rip+seq]
    cmp dword ptr [rip+seq],FRAMES
    jb next
    lea rdx,[rip+idx]
    mov r8d,32*FRAMES+8
    transfer WriteFile,fileOut
    mov eax,[rip+movieSize]
    add eax,offset HEADER-4+FRAMES*32
    mov [rip+riffSize],eax
    mov rcx,[rip+fileOut]
    xor edx,edx
    xor r8d,r8d
    xor r9d,r9d
    call SetFilePointerEx
    test eax,eax
    jz error
    lea rdx,[rip+avi]
    mov r8d,offset HEADER
    transfer WriteFile,fileOut
    .irp h,fileOut,fileV,fileA
        mov rcx,[rip+\h]
        call CloseHandle
    .endr
    xor ecx,ecx
    call ExitProcess
error:
    mov ecx,1
    call ExitProcess
.include "src/jpeg.s"
