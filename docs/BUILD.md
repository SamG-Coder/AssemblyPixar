# Building GLOW

The film plays as a standalone video. These instructions are for rebuilding it or changing a scene. Start in the repository root.

## Tools

| Component | Tested configuration |
| --- | --- |
| Host | 64-bit Windows with AVX2, FMA and BMI2 |
| Shell | PowerShell 7.6. Use 7.4 or newer for binary redirection. |
| CPU assembler and linker | [LLVM-MinGW](https://github.com/mstorsjo/llvm-mingw) with Clang 22 and `llvm-dlltool` on PATH |
| GPU assembler | [NVIDIA CUDA Toolkit](https://developer.nvidia.com/cuda-downloads) with `ptxas` 13.3 on PATH |
| Renderer | NVIDIA GeForce RTX 5080 with a compatible driver. The PTX and cubin target `sm_120`. |
| Packaging | The assembly master writer produces AVI. [FFmpeg](https://ffmpeg.org/download.html) is optional for previews, MP4 conversion and checks. |

The renderer selects CUDA device zero and loads `build\lens.cubin` relative to its working directory. Rebuilding the entire film takes about 27 GB of free disk space, plus space for any MP4 exports. Use a filesystem that supports files larger than 4 GB.

## Assemble

```powershell
.\build.ps1
```

Clang expands the PTX macros and assembles the x86-64 sources. NVIDIA’s `ptxas` assembles the GPU kernels. The linker builds two Windows programs without a C runtime. You can pass `-HostOnly` or `-GpuOnly` when working on just one side.

| Output | Role |
| --- | --- |
| `glow.exe` | Builds the scene and launches the renderer, or synthesizes the score. |
| `build\lens.cubin` | GPU kernels for geometry, shading, strands and camera effects. |
| `master.exe` | Reads the raw picture and sound files and writes `Glow.avi`. |

## Check a single frame

```powershell
.\glow.exe 683 684 1 1920 4 8 > build\still.rgba
if ($LASTEXITCODE -or (Get-Item build\still.rgba).Length -ne 8294400) { throw 'Incomplete frame' }
ffmpeg -v error -f rawvideo -pixel_format rgba -video_size 1920x1080 -i build\still.rgba -frames:v 1 -y build\still.png
```

The six integer arguments specify the first frame, exclusive end frame, frame stride, width, spatial samples and shutter samples. Width must be a positive multiple of 16 up to 3840. Height follows the 16:9 aspect ratio. Use `960 1 1` as the last three arguments for a fast preview. Progress is written to standard error. Keep that stream separate from the binary picture data.

## Render the master

These commands replace any existing intermediate files and `Glow.avi` in this working directory. The frame and audio outputs are independent. The encoder expects both files at their exact sizes.

```powershell
.\glow.exe 0 2880 1 1920 4 8 > build\frames.rgba
if ($LASTEXITCODE -or (Get-Item build\frames.rgba).Length -ne 23887872000) { throw 'Incomplete render' }

.\glow.exe 9999 > build\score.pcm
if ($LASTEXITCODE -or (Get-Item build\score.pcm).Length -ne 23040000) { throw 'Incomplete score' }

.\master.exe
if ($LASTEXITCODE) { throw 'AVI writer failed' }
```

The output contains 2,880 independently coded Motion JPEG pictures and 5,760,000 stereo sample frames. The 24 Hz picture clock and 48 kHz audio clock meet every 2,000 samples. Frame zero starts in black.

## Export the MP4s

The two exports start from the same AVI. The first changes only the container and keeps both encoded streams intact. The second converts full-range JPEG colour to video-range BT.709 and encodes H.264 High Profile and AAC for wider playback support. Both move the MP4 index to the beginning. The commands use `-n` to protect existing exports.

```powershell
ffmpeg -n -i Glow.avi -map 0:v:0 -map 0:a:0 -c copy -video_track_timescale 24000 -movflags +faststart -metadata title=GLOW Glow-exact.mp4

ffmpeg -n -i Glow.avi -map 0:v:0 -map 0:a:0 `
  -vf "scale=in_color_matrix=bt601:out_color_matrix=bt709:in_range=full:out_range=limited:flags=lanczos+accurate_rnd+full_chroma_int,format=yuv420p" `
  -c:v libx264 -preset slow -crf 14 -profile:v high -level:v 4.1 -pix_fmt yuv420p `
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -color_range tv `
  -fps_mode passthrough -video_track_timescale 24000 -c:a aac -b:a 320k -ar 48000 -ac 2 `
  -movflags +faststart -metadata title=GLOW Glow.mp4
```

The release used FFmpeg 9.0. If an older muxer rejects PCM in MP4, use the H.264/AAC export or update FFmpeg.

## Verify

```powershell
foreach ($movie in 'Glow.mp4','Glow-exact.mp4') {
    ffprobe -v error -show_entries 'stream=codec_name,width,height,r_frame_rate,nb_frames,sample_rate,channels:format=duration' -of compact $movie
    ffmpeg -v error -xerror -i $movie -map 0:v -map 0:a -f null -
    if ($LASTEXITCODE) { throw "Decode failed for $movie" }
}
foreach ($movie in 'Glow.avi','Glow-exact.mp4') {
    ffmpeg -v error -i $movie -map 0 -c copy -f streamhash -hash sha256 -
}
```

The two stream-hash pairs must match for a lossless remux. The reference master has video SHA-256 `f43ace0c44e553dbb263aa45182ad8583e9cd8a6ac463ae10594461cd41c6230` and audio SHA-256 `81870d619b33da2d6398b54a8b9ea200939b7074ad4443c6afb361f4d9435835`. The [whole-file checksums](SHA256SUMS) apply to the published MP4s. Different GPU, assembler or encoder versions can change a rebuild’s bytes.
