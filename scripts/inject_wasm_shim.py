"""Post-process a Godot web export so it can be hosted where only common file
types are served and no file may exceed 32 MB:
  index.wasm -> gzip -> base64 -> index.wasm.txt
  index.pck  ->         base64 -> index.pck.txt
A small fetch() shim in index.html turns them back into the real bytes."""
import sys, os, gzip, base64
web = sys.argv[1]
wasm = os.path.join(web, 'index.wasm'); pck = os.path.join(web, 'index.pck')
if os.path.exists(wasm):
    open(wasm + '.txt', 'w').write(base64.b64encode(gzip.compress(open(wasm, 'rb').read(), 9)).decode())
    os.remove(wasm)
if os.path.exists(pck):
    open(pck + '.txt', 'w').write(base64.b64encode(open(pck, 'rb').read()).decode())
    os.remove(pck)
p = os.path.join(web, 'index.html')
s = open(p).read()
shim = r'''		<script>
// Hosting only serves common file types, so the engine and game data ship as
// base64 text (the engine also gzip-compressed). Turn them back into bytes here.
(function () {
	const realFetch = window.fetch.bind(window);
	function b64ToBytes(txt) {
		const bin = atob(txt.trim());
		const out = new Uint8Array(bin.length);
		for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
		return out;
	}
	window.fetch = function (input, init) {
		const url = typeof input === 'string' ? input : (input && input.url) || '';
		const isWasm = /index\.wasm(\?|$)/.test(url);
		const isPck = /index\.pck(\?|$)/.test(url);
		if (!isWasm && !isPck) return realFetch(input, init);
		const txtUrl = url.replace(/index\.(wasm|pck)/, 'index.$1.txt');
		return realFetch(txtUrl, init).then(function (res) {
			if (!res.ok) return res;
			return res.text().then(function (txt) {
				const bytes = b64ToBytes(txt);
				if (isPck) {
					return new Response(bytes, { status: 200, headers: { 'Content-Type': 'application/octet-stream', 'Content-Length': String(bytes.length) } });
				}
				const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
				return new Response(stream, { status: 200, headers: { 'Content-Type': 'application/wasm' } });
			});
		});
	};
})();
		</script>
		<script src="index.js"></script>'''
if 'index.$1.txt' not in s:
    s = s.replace('\t\t<script src="index.js"></script>', shim, 1)
open(p, 'w').write(s)
