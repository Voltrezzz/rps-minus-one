#!/bin/sh
# Optional regression check. Requires Git, CMake, a C++ compiler and Node 18+.
set -eu

root=$(CDPATH= cd "$(dirname "$0")/.." && pwd)
cd "$root"
revision=d887211b75e60b105b24268869b331159d79c218
export GIT_NO_LAZY_FETCH=1
if ! git cat-file -e "$revision^{commit}" 2>/dev/null; then
    echo "Missing browser revision $revision. Fetch it manually and rerun:" >&2
    echo "  git fetch --no-tags origin $revision" >&2
    exit 1
fi

scratch=$(mktemp -d "${TMPDIR:-/tmp}/minusone-browser.XXXXXXXX")
trap 'rm -rf "$scratch"' EXIT
trap 'exit 1' HUP INT TERM

# Only the bridge and web client come from the archive. Quoted includes in
# bridge.cpp must resolve to the current engine headers, never the old ones.
git archive --format=tar "$revision" src/bridge.cpp web > "$scratch/browser.tar"
tar -xf "$scratch/browser.tar" -C "$scratch"
cat > "$scratch/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(BrowserCompatibility LANGUAGES CXX)
add_subdirectory("${MINUSONE_SOURCE_DIR}" core EXCLUDE_FROM_ALL)
add_executable(browser_compat src/bridge.cpp)
target_link_libraries(browser_compat PRIVATE minusone_engine)
add_executable(reference "${MINUSONE_SOURCE_DIR}/tests/godot/reference.cpp")
target_link_libraries(reference PRIVATE minusone_engine)
# Both Node tests launch ../build/minusone_bridge, even on multi-config builds.
set_target_properties(browser_compat PROPERTIES OUTPUT_NAME minusone_bridge)
set_target_properties(browser_compat reference PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY_DEBUG "${CMAKE_BINARY_DIR}")
CMAKE

cmake -S "$scratch" -B "$scratch/build" -DMINUSONE_SOURCE_DIR="$root" \
    -DBUILD_TESTING=OFF -DCMAKE_BUILD_TYPE=Debug
cmake --build "$scratch/build" --config Debug --target browser_compat reference --parallel 2
node --test "$scratch/web/session.test.mjs" "$scratch/web/server.test.mjs"

# Compare the same native reference used by the GDScript replay.
cd "$scratch/build"
node --input-type=module <<'JS'
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';

const trace = execFileSync('./reference', {encoding: 'utf8'}).trim().split('\n');
const steps = trace.map(row => row.split('\t'));
const input = steps.map(([command]) => command + '\n').join('');
const lines = execFileSync('./minusone_bridge', {input, encoding: 'utf8'}).trim().split('\n');
assert.ok(steps.length > 0);
assert.equal(lines.length, steps.length);
for (const [i, line] of lines.entries()) {
    const response = JSON.parse(line);
    assert.equal(response.ok, true);
    assert.deepEqual(response.state, JSON.parse(steps[i][1]));
}
console.log('Browser bridge matched', steps.length, 'native snapshots.');
JS
