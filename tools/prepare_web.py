"""Prepare a static Godot Pages export without changing any game assets."""
import gzip
import hashlib
from pathlib import Path
import sys
import shutil

site = Path(sys.argv[1])
html = site / "index.html"
page = html.read_text()
tag = '<script src="index.js"></script>'
if tag not in page or "minus-loader" in page:
    raise SystemExit("Expected a fresh Godot 4.7 export")
raw = (site / "index.side.wasm").read_bytes()
packed = gzip.compress(raw, compresslevel=6, mtime=0)
name = f"engine-{hashlib.sha256(packed).hexdigest()[:12]}.bin"
for old in site.glob("engine-*.bin"):
    old.unlink()
(site / name).write_bytes(packed)
# Keep the original file for browsers without native decompression support.
loader = """
<script id="minus-loader">
(() => {
    if (!window.DecompressionStream) return;
    const original = window.fetch.bind(window);
    const side = new URL("index.side.wasm", document.baseURI);
    // Download while Godot fetches its pack and initializes the main module.
    const transfer = original("PACKED_FILE").catch(() => null);
    window.fetch = async (input, options) => {
        const url = new URL(input instanceof Request ? input.url : input, document.baseURI);
        if (url.origin === side.origin && url.pathname === side.pathname) {
            const response = await transfer;
            if (response?.ok && !response.bodyUsed) {
                const stream = response.body.pipeThrough(new DecompressionStream("gzip"));
                return new Response(stream, {headers: {
                    "Content-Type": "application/wasm", "Content-Length": "RAW_SIZE"
                }});
            }
        }
        return original(input, options);
    };
})();
</script>
""".replace("PACKED_FILE", name).replace("RAW_SIZE", str(len(raw)))
style = """
<style>
#status {background: radial-gradient(ellipse at 50% 43%, #231b14, #080908 63%); color:#e5d4b9}
#status::before {content:"MINUS ONE";font:bold clamp(2rem,7vw,6rem) Georgia,serif;letter-spacing:.13em}
#status::after {content:"TWO HANDS. ONE CHOICE. IT REMEMBERS.";font:clamp(9px,1vw,14px) monospace;letter-spacing:.15em;color:#bd9473;margin:1rem 0}
#status-progress {accent-color:#be5738;width:min(68vw,370px);height:5px;bottom:26%}
</style>
"""
for script in ("peerjs.min.js", "rooms.js"):
    shutil.copyfile(Path(__file__).parent / "web" / script, site / script)
    version = hashlib.sha256((site / script).read_bytes()).hexdigest()[:12]
    loader += f'<script src="{script}?v={version}"></script>\n'
html.write_text(page.replace(tag, loader + tag).replace("</head>", style + "</head>"))
print(f"Godot side module: {len(raw):,} bytes to {len(packed):,} bytes")
