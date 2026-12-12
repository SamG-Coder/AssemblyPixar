# GLOW

**A two-minute 3D animated film made in x86-64 and NVIDIA PTX assembly.**

A sleepy blue bird meets a firefly in a moonlit clearing. When a storm puts out the firefly’s light, the bird finds a use for its wings.

[![A blue bird meets a firefly, shelters it in the rain and takes flight](docs/glow.webp)](https://github.com/SamG-Coder/AssemblyPixar/releases/tag/v1.0.0)

**[Download the film · MP4 · 340 MB](https://github.com/SamG-Coder/AssemblyPixar/releases/download/v1.0.0/Glow.mp4)** &nbsp; · &nbsp; [Original streams · MP4 · 1.73 GB](https://github.com/SamG-Coder/AssemblyPixar/releases/download/v1.0.0/Glow-exact.mp4) &nbsp; · &nbsp; [Build guide](docs/BUILD.md) &nbsp; · &nbsp; [MIT license](LICENSE)

Both files run **2:00** at **1920 × 1080, 24 fps** with **48 kHz stereo**. Choose the smaller H.264/AAC file for everyday playback. The larger MP4 carries the original Motion JPEG 4:4:4 and 16-bit PCM streams byte for byte. Player support for that combination varies.

## From a line of assembly to a frame of film

The source defines every character, motion, camera, surface, instrument and sound cue. The film uses no imported models, texture maps or recorded samples. The Windows program builds the scene and the GPU traces the rays. A second x86-64 program encodes the original AVI. FFmpeg handles the MP4 distribution copies and this page’s preview.

| Explore | What happens there |
| --- | --- |
| [Character rigs](src/cast.s) and [animation](src/actions.s) | The bird’s gaze, blinks, beak and wing joints follow timed curves. The firefly has a separate flight path and light intensity. |
| [Cameras](src/shots.s) and [transforms](src/rig.s) | 26 shots follow the pair from the forest floor to the sky. |
| [Clearing](src/garden.s), [forest](src/forest.s) and [effects](src/effects.s) | Seeded placement builds the plants. Flight curves drive the firefly’s trailing sparks. |
| [Ray tracing](src/trace.ptx) and [materials](src/surface.ptx) | The renderer bins solids into 16 × 16 pixel tiles, solves ray intersections in local coordinates and shades the closest surface. |
| [Plumage](src/fur.ptx) and [lens](src/finish.ptx) | A separate pass projects 524,288 candidate strands. Eight shutter times and four primary samples per pixel at each time capture motion and fine edges. |
| [Score](src/music.s) and [synthesizer](src/score.s) | Oscillators and filtered noise produce the music, bird calls, wingbeats, rain and thunder. |
| [JPEG encoder](src/jpeg.s) and [AVI writer](src/master.s) | AVX2 transforms and Huffman coding compress each frame. The writer interleaves 2,000 stereo sample frames per picture. |

## Render a frame

The tested setup uses Windows x64, PowerShell 7.4+, LLVM-MinGW and the NVIDIA PTX assembler targeting `sm_120`. No NVIDIA hardware is needed to watch the film.

```powershell
.\build.ps1
.\glow.exe 683 684 1 1920 4 8 > build\still.rgba
```

That command renders a frame at 28.46 seconds. The [build guide](docs/BUILD.md) covers viewing the frame, rendering all 2,880 frames, synthesizing the soundtrack and packaging the movie. The [release checksums](docs/SHA256SUMS) identify both MP4 files.

## License

[MIT](LICENSE) © 2026 SamG-Coder. GLOW is an independent production.
