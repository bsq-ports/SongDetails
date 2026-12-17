# SongDetails for Quest

SongDetails provides BeatSaver song metadata to Beat Saber mods on Quest.

## Build

Install QPM2, PowerShell 7, CMake 3.22 or newer and Ninja. Clone and bootstrap
[vcpkg](https://github.com/microsoft/vcpkg), then set `VCPKG_ROOT` to its checkout.
Run these commands from the project root.

```shell
qpm2 ndk resolve -d
qpm2 restore
qpm2 qmod zip
qpm2 qpkg --no-build song-details.qpkg
```

QPM2 selects Android NDK 30. CMake uses the same NDK to install the Protobuf
and Brotli versions pinned by the `vcpkg.json` baseline for `arm64-android`.
Use a vcpkg checkout that includes that baseline. CMake runs the matching host
`protoc` to generate C++ from `include/SongProto.proto`. The first build can
take several minutes.

- `SongDetails.qmod` contains the stripped library and declares libcurl and Paper as runtime dependencies.
- `song-details.qpkg` contains the public headers and stripped library for QPM2 consumers.
- `build/debug/libsongdetails.so` retains debug symbols for troubleshooting.

## Use in a mod

Add `song-details` as a QPM2 dependency with `"qmod": "required"`, restore the
dependencies and include the public header.

```cpp
#include <song-details/SongDetails.hpp>
```
