// Run after: dart compile js tool/menu_music_web_check.dart -o build/menu_music_web_check.js
// Uses real Chrome playback with autoplay restrictions, not an audio mock.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const delay = ms => new Promise(resolve => setTimeout(resolve, ms));
const html = `<!doctype html><base href="/game/"><body>
<button id="start">Music</button><button id="stop">Stop</button><button id="dispose">Dispose</button><button id="click">Click sound</button>
<script>
const originalPlay = HTMLMediaElement.prototype.play;
HTMLMediaElement.prototype.play = function() {
  if (this.src.endsWith('/ui_click.wav')) {
    window.clickVoices ??= new Set(); window.clickVoices.add(this);
    window.clickPlays = (window.clickPlays || 0) + 1;
    return originalPlay.call(this);
  }
  window.menuAudio = this;
  if (location.search.includes('pending') && !window.firstAttempt) {
    window.firstAttempt = true;
    return new Promise(() => {});
  }
  return originalPlay.call(this);
};
</script><script src="menu_music_web_check.js"></script></body>`;
const server = http.createServer((req, res) => {
  const url = req.url.split('?')[0];
  if (url === '/game/') {
    res.setHeader('Content-Type', 'text/html'); res.end(html); return;
  }
  const files = {
    '/game/menu_music_web_check.js': ['build/menu_music_web_check.js', 'application/javascript'],
    '/game/assets/assets/audio/menu_music.wav': ['assets/audio/menu_music.wav', 'audio/wav'],
    '/game/assets/assets/audio/ui_click.wav': ['assets/audio/ui_click.wav', 'audio/wav'],
  };
  const file = files[url];
  if (!file) { res.writeHead(404); res.end(); return; }
  res.setHeader('Content-Type', file[1]);
  res.setHeader('Content-Length', fs.statSync(path.join(root, file[0])).size);
  fs.createReadStream(path.join(root, file[0])).pipe(res);
});
let chrome, socket;
const deadline = setTimeout(() => {
  console.error('Browser verification exceeded 55 seconds');
  socket?.close(); chrome?.kill(); server.close(); process.exit(1);
}, 55000);
(async () => {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const origin = `http://127.0.0.1:${server.address().port}`;
  console.log('Serving browser audio harness');
  const profile = path.join(root, 'build', `menu-audio-chrome-${Date.now()}`);
  chrome = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', [
    '--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check',
    '--remote-debugging-port=0', `--user-data-dir=${profile}`,
    '--autoplay-policy=document-user-activation-required', 'about:blank',
  ], { windowsHide: true, stdio: 'ignore' });
  const portFile = path.join(profile, 'DevToolsActivePort');
  for (let n = 0; !fs.existsSync(portFile) && n < 100; n++) await delay(100);
  const port = fs.readFileSync(portFile, 'utf8').split('\n')[0];
  console.log('Chrome debugger ready');
  const [page] = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
  socket = new WebSocket(page.webSocketDebuggerUrl);
  await new Promise(resolve => socket.addEventListener('open', resolve, { once: true }));
  console.log('Connected to Chrome');
  const pending = new Map(); let seq = 0;
  socket.addEventListener('message', event => {
    const data = JSON.parse(event.data);
    if (pending.has(data.id)) {
      const [resolve, reject] = pending.get(data.id); pending.delete(data.id);
      if (data.error) reject(Error(JSON.stringify(data.error))); else resolve(data.result);
    }
  });
  function cdp(method, params = {}) {
    return new Promise((resolve, reject) => {
      const id = ++seq; pending.set(id, [resolve, reject]);
      socket.send(JSON.stringify({ id, method, params }));
    });
  }
  async function evaluate(expression) {
    const result = await cdp('Runtime.evaluate', { expression, returnByValue: true });
    if (result.exceptionDetails) throw Error(JSON.stringify(result.exceptionDetails));
    return result.result.value;
  }
  async function waitFor(expression) {
    for (let n = 0; n < 100; n++) {
      if (await evaluate(expression)) return;
      await delay(100);
    }
    throw Error(`Timed out: ${expression}`);
  }
  async function click(id) {
    const point = await evaluate(`(()=>{const r=document.getElementById('${id}').getBoundingClientRect();return {x:r.x+r.width/2,y:r.y+r.height/2}})()`);
    await cdp('Input.dispatchMouseEvent', { type: 'mousePressed', button: 'left', clickCount: 1, ...point });
    await cdp('Input.dispatchMouseEvent', { type: 'mouseReleased', button: 'left', clickCount: 1, ...point });
  }
  for (const query of ['', '?pending']) {
    await cdp('Page.navigate', { url: `${origin}/game/${query}` });
    await waitFor('document.body?.dataset.ready === "true" && !!window.menuAudio');
    await delay(200);
    assert.equal(await evaluate('menuAudio.paused'), true, 'Autoplay must start blocked/pending');
    await click('start');
    await waitFor('menuAudio.currentTime > .25 && !menuAudio.paused');
    assert.equal(await evaluate('menuAudio.loop'), true);
    assert.equal(await evaluate('menuAudio.volume'), .38);
    assert.equal(await evaluate('menuAudio.error'), null);
    for (let n = 0; n < 5; n++) await click('click');
    await waitFor('[...clickVoices].some(a => a.currentTime > .01)');
    assert.equal(await evaluate('document.body.dataset.clicks'), '5');
    assert.equal(await evaluate('clickPlays'), 5);
    assert.equal(await evaluate('clickVoices.size'), 3);
    assert.equal(await evaluate('[...clickVoices].every(a => !a.loop && a.volume === .45 && !a.error)'), true);
    assert.equal(await evaluate('menuAudio.paused'), false, 'Clicks must not pause music');
    await waitFor('[...clickVoices].every(a => a.ended)');
    console.log('PASS: rapid button clicks play short audio with music; callbacks run immediately');
    await click('stop');
    const position = await evaluate('menuAudio.currentTime');
    await delay(300);
    assert.equal(await evaluate('menuAudio.paused'), true);
    assert.ok(Math.abs(await evaluate('menuAudio.currentTime') - position) < .02);
    await click('start');
    await waitFor(`menuAudio.currentTime > ${position + .2} && !menuAudio.paused`);
    await click('dispose');
    assert.equal(await evaluate('menuAudio.paused'), true);
    console.log(`PASS: real Chrome ${query ? 'pending first play' : 'blocked autoplay'} → click playback → pause → resume → dispose`);
  }
})().catch(error => { console.error(error); process.exitCode = 1; }).finally(() => {
  clearTimeout(deadline);
  socket?.close(); chrome?.kill(); server.close();
});
