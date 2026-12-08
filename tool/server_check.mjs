// Runs tool/server_check.dart in headless Chrome against local Firebase
// emulators. Needs Node, Chrome, the Firebase CLI and Java (Android Studio's
// is used if there is no other).   node tool/server_check.mjs
import { spawn, spawnSync, execSync } from 'node:child_process';
import { createServer } from 'node:http';
import { existsSync, mkdtempSync, readFileSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { delimiter, extname, join } from 'node:path';

const site = 'build/server_check';
const chromePath =
  process.env.CHROME_EXECUTABLE ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';

if (process.argv[2] !== 'inside') {
  // Outer run: build the check, then run this file again inside the emulators.
  execSync(`flutter build web -t tool/server_check.dart -o ${site}`, { stdio: 'inherit' });
  const studio = 'C:/Program Files/Android/Android Studio/jbr/bin';
  const env = { ...process.env };
  const pathKey = Object.keys(env).find((k) => k.toLowerCase() === 'path');
  if (existsSync(studio)) env[pathKey] = studio + delimiter + env[pathKey];
  const run = spawnSync(
    'firebase emulators:exec --project demo-yoga --only auth,firestore "node tool/server_check.mjs inside"',
    { stdio: 'inherit', shell: true, env },
  );
  process.exit(run.status ?? 1);
}

const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm' };
const server = createServer((request, response) => {
  let file = join(site, new URL(request.url, 'http://x').pathname);
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!existsSync(file)) return response.writeHead(404).end();
  response.writeHead(200, { 'content-type': types[extname(file)] ?? 'application/octet-stream' });
  response.end(readFileSync(file));
});
await new Promise((r) => server.listen(5055, '127.0.0.1', r));

const chrome = spawn(chromePath, [
  '--headless=new', '--remote-debugging-port=9444',
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'yoga-check-'))}`, 'about:blank',
]);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let page;
for (let i = 0; i < 40 && !page; i++) {
  await sleep(500);
  try {
    page = (await (await fetch('http://127.0.0.1:9444/json')).json()).find((t) => t.type === 'page');
  } catch {}
}
const ws = new WebSocket(page.webSocketDebuggerUrl);
await new Promise((r) => (ws.onopen = r));
const finish = (code) => {
  chrome.kill();
  server.close();
  process.exit(code);
};
ws.onmessage = (event) => {
  const message = JSON.parse(event.data);
  if (message.method !== 'Runtime.consoleAPICalled') return;
  const text = message.params.args.map((a) => a.value ?? a.description).join(' ');
  if (text.startsWith('CHECK') || text.startsWith('DONE')) console.log(text);
  if (text.startsWith('DONE')) finish(text.endsWith('failures=0') ? 0 : 1);
};
ws.send(JSON.stringify({ id: 1, method: 'Runtime.enable' }));
ws.send(JSON.stringify({ id: 2, method: 'Page.navigate', params: { url: 'http://127.0.0.1:5055/' } }));
setTimeout(() => {
  console.log('Timed out after 3 minutes.');
  finish(1);
}, 180000);
