# MINUS ONE on GitHub Pages

The Web preset exports the original Godot project with its Compatibility renderer, scenes, lighting, textures, rigs, audio, and game modes. It links the same C++ engine as a WebAssembly GDExtension. The build uses a single-threaded Godot template so it can run on standard GitHub Pages without cross-origin isolation headers.

## Build

Install the Godot 4.7.2 editor and matching export templates. Activate Emscripten 4.0.20 and put CMake 3.24 or newer on PATH. Run from the repository root.

```sh
tools/export_web.sh
python3 -m http.server 8769 --directory build/web-pages
```

Open localhost on port 8769. The website needs WebGL 2 and WebAssembly. Interact with the page to start audio if the browser blocks autoplay. Settings and opponent history are local to the browser origin and profile. Storage restrictions or clearing site data can remove saved progress.

## Publish

Publish the contents of `build/web-pages` at the root of the `gh-pages` branch. In the repository's Pages settings, choose **Deploy from a branch**, **gh-pages** and **/ (root)**. Keep all exported files together, including the WebAssembly binaries and the data pack. The expected project URL is https://voltrezzz.github.io/rps-minus-one/.

The initial `gh-pages` build was tested in Chromium on a plain HTTP server. The smoke test loaded the full 3D room, started Endless, accepted both gestures and a withdrawal, and reached round resolution. The browser used software graphics, so this check does not establish performance on player hardware.

## Loading and frame pacing

The export script uses Python 3 to run `tools/prepare_web.py`. It generates a gzip copy of the largest Godot module, starts its fetch before the runtime initializes and streams decompressed bytes to the original WebAssembly loader. The original stays available for clients without DecompressionStream. Keep the .bin file opaque on the server. Check the Network tab for one engine .bin request and no index.side.wasm request on a modern browser. The other engine and game files still transfer separately. Loading also includes shader compilation and scene construction.

Auto is the browser default. It checks 3.2-second windows of foreground frame rate, downscales below 26 FPS and steps back up above 51 FPS. Only the 3D target changes. Press S then V for fixed resolution. Use F2 for Low, which also disables shadows, grain and dust. The browser needs hardware acceleration for smooth WebGL. Do not extrapolate from desktop software rendering tests.

The export includes PeerJS and the room bridge. Keep both scripts beside index.html. The default browser build hosts matches over WebRTC. See [MULTIPLAYER.md](MULTIPLAYER.md) for network requirements and optional dedicated hosting.
