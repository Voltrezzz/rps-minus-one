#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Use the Emscripten SDK and matching Godot export templates.
emcmake cmake -S . -B build/web-native \
    -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
    -DMINUSONE_BUILD_GODOT=ON -DGODOTCPP_THREADS=OFF "$@"
cmake --build build/web-native --target minusone_godot --parallel 4

mkdir -p build/web-pages
godot --headless --path game --import
godot --headless --path game --export-release "GitHub Pages" "$PWD/build/web-pages/index.html"
test -s build/web-pages/index.wasm
test -s build/web-pages/index.side.wasm
test -s build/web-pages/index.pck
test -s build/web-pages/libminusone.web.template_release.wasm32.nothreads.wasm
cp -r docs/licenses build/web-pages/
touch build/web-pages/.nojekyll
python3 tools/prepare_web.py build/web-pages
