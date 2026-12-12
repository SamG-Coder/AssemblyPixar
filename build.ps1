param([switch]$HostOnly, [switch]$GpuOnly)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
[void](New-Item -ItemType Directory -Force -Path build)
if (!$HostOnly) {
    # Only expand assembly macros. The PTX goes straight to NVIDIA's assembler.
    clang -E -P -x assembler-with-cpp src/lens.ptx -o build/lens.ptx
    if ($LASTEXITCODE) { throw "Macro expansion failed" }
    ptxas -arch=sm_120 -O3 -v build/lens.ptx -o build/lens.cubin
    if ($LASTEXITCODE) { throw "GPU assembly failed" }
}
if (!$GpuOnly) {
    llvm-dlltool -m i386:x86-64 -d src/nvcuda.def -l build/nvcuda.a
    if ($LASTEXITCODE) { throw "Driver import library failed" }
    clang -c -x assembler src/glow.s -o build/glow.obj
    if ($LASTEXITCODE) { throw "Scene assembly failed" }
    clang -nostdlib "-Wl,-e,entry" "-Wl,--subsystem,console" -o glow.exe build/glow.obj build/nvcuda.a -lkernel32
    if ($LASTEXITCODE) { throw "Scene link failed" }
    clang -c -x assembler src/master.s -o build/master.obj
    if ($LASTEXITCODE) { throw "Encoder assembly failed" }
    clang -nostdlib "-Wl,-e,entry" "-Wl,--subsystem,console" -o master.exe build/master.obj -lkernel32
    if ($LASTEXITCODE) { throw "Encoder link failed" }
}
