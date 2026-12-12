// Build the public static variant from the verified single-threaded Web export.
// The Replit edge served HTTP 500 for a full 39.5 MB .wasm, even though HEAD
// succeeded. A gzip payload fits comfortably alongside the ordinary game pack.
import { readFile, writeFile, mkdir, copyFile, rm } from 'node:fs/promises';
import { gzipSync, gunzipSync } from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';
import { execFileSync } from 'node:child_process';
import assert from 'node:assert/strict';

const root = fileURLToPath(new URL('../exports/', import.meta.url));
const input = join(root, 'web');
const output = join(root, 'static');
const archive = join(root, 'lost-wages-static.zip');
const files = ['index.html', 'index.js', 'index.pck', 'index.png', 'index.apple-touch-icon.png',
  'index.icon.png', 'index.audio.position.worklet.js', 'index.audio.worklet.js'];
const engine = await readFile(join(input, 'index.wasm'));
const compressed = gzipSync(engine, { level: 9 });
assert.deepEqual(gunzipSync(compressed), engine);
assert.ok(compressed.length < 15_000_000, 'Unexpected compressed engine size');

// Local to the Godot preloader. Leave all non-engine requests, retries and
// progress reporting alone. The stream reports the original byte count.
const original = await readFile(join(input, 'index.js'), 'utf8');
const fetchCall = 'return fetch(file).then(function (response) {';
assert.equal(original.split(fetchCall).length, 2, 'Review Godot preloader after an engine upgrade');
const patched = original.replace(fetchCall, `return fetch(file.endsWith('.wasm') ? file + '.bin' : file).then(async function (response) {
			if (response.ok && file.endsWith('.wasm')) {
				if (typeof DecompressionStream === 'undefined') {
					throw new Error('This game needs gzip support. Please use an up-to-date browser.');
				}
				const bytes = await new Response(response.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
				if (bytes.byteLength !== fileSize) throw new Error('Incomplete game engine download. Please reload.');
				response = new Response(bytes, { headers: { 'Content-Type': 'application/wasm' } });
			}`);
const html = await readFile(join(input, 'index.html'), 'utf8');
assert.ok(html.includes('"index.wasm":' + engine.length));
await mkdir(output, { recursive: true });
await Promise.all(files.map(file => file === 'index.js'
  ? writeFile(join(output, file), patched)
  : copyFile(join(input, file), join(output, file))));
files.push('index.wasm.bin');
await writeFile(join(output, 'index.wasm.bin'), compressed);
// Explicit allow-list so stale files and local configuration never ship.
await rm(archive, { force: true });
execFileSync('zip', ['-q', '-X', archive, ...files], { cwd: output });
console.log({ archive, engineBytes: engine.length, gzipBytes: compressed.length, files: files.length });
