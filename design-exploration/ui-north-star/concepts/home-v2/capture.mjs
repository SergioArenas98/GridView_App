import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { setTimeout as pause } from 'node:timers/promises';

const dir = fileURLToPath(new URL('.', import.meta.url));
const font = resolve(dir, '../../../../assets/fonts/archivo/Archivo-Variable.ttf');
const width = 390;
const height = 844;

async function fontDataUrl() {
  return `data:font/ttf;base64,${(await readFile(font)).toString('base64')}`;
}

async function capture() {
  const chromePath = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
  const profile = await mkdtemp(join(dir, '.capture-profile-'));
  const chrome = spawn(chromePath, [
    '--headless=new', '--remote-debugging-port=0', '--hide-scrollbars', '--force-color-profile=srgb', '--disable-lcd-text',
    '--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run',
    `--user-data-dir=${profile}`, 'about:blank',
  ], { stdio: ['ignore', 'ignore', 'pipe'], windowsHide: true });
  let ws;
  try {
    const debuggerUrl = await new Promise((ok, fail) => {
      const timer = setTimeout(() => fail(new Error('Chrome did not open a debugger')), 12000);
      chrome.on('error', (error) => { clearTimeout(timer); fail(error); });
      chrome.stderr.on('data', (data) => {
        const match = data.toString().match(/DevTools listening on (ws:\/\/[^\s]+)/);
        if (match) { clearTimeout(timer); ok(new URL(match[1])); }
      });
    });
    const targets = await (await fetch(`http://${debuggerUrl.host}/json/list`)).json();
    ws = new WebSocket(targets.find((target) => target.type === 'page').webSocketDebuggerUrl);
    await new Promise((ok, fail) => {
      ws.addEventListener('open', ok, { once: true });
      ws.addEventListener('error', fail, { once: true });
    });
    const pending = new Map();
    let nextId = 0;
    ws.addEventListener('message', ({ data }) => {
      const message = JSON.parse(data);
      const callbacks = pending.get(message.id);
      if (!callbacks) return;
      pending.delete(message.id);
      if (message.error) callbacks.fail(new Error(message.error.message));
      else callbacks.ok(message.result);
    });
    const send = (method, params = {}) => new Promise((ok, fail) => {
      const id = ++nextId;
      pending.set(id, { ok, fail });
      ws.send(JSON.stringify({ id, method, params }));
    });
    const evaluate = async (expression) => {
      const result = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (result.exceptionDetails) throw new Error(result.exceptionDetails.exception?.description ?? result.exceptionDetails.text);
      return result.result.value;
    };
    const viewport = (w, h) => send('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: 1, mobile: true });
    const open = async (file) => {
      const url = pathToFileURL(file).href;
      await send('Page.navigate', { url });
      for (let i = 0; i < 60; i++) {
        if (await evaluate(`location.href === ${JSON.stringify(url)} && document.readyState === 'complete'`)) return;
        await pause(50);
      }
      throw new Error(`Timed out opening ${file}`);
    };
    const screenshot = async (w, h) => (await send('Page.captureScreenshot', {
      format: 'png', captureBeyondViewport: true, clip: { x: 0, y: 0, width: w, height: h, scale: 1 },
    })).data;
    const save = (name, png) => writeFile(join(dir, name), Buffer.from(png, 'base64'));

    await send('Network.enable');
    await send('Network.setBlockedURLs', { urls: ['http://*', 'https://*'] });
    await viewport(width, height);
    await open(join(dir, 'index.html'));
    await evaluate('document.fonts.ready.then(() => Promise.all([...document.images].map((image) => image.decode())))');
    const checked = await evaluate(`(() => {
      const tabs = [...document.querySelectorAll('.tab')];
      const rail = document.querySelector('.bottom').getBoundingClientRect();
      const thirdSession = document.querySelector('.session-list > :nth-child(3)').getBoundingClientRect();
      if (innerWidth !== 390 || innerHeight !== 844 || !document.fonts.check('750 26px Archivo')
          || tabs.length !== 4 || !tabs.every(t => t.clientWidth === t.scrollWidth)
          || thirdSession.bottom > rail.top || rail.bottom !== 844) throw new Error('Home viewport check failed');
      return { width: innerWidth, height: innerHeight, navigationTop: rail.top, thirdSessionBottom: thirdSession.bottom };
    })()`);
    const concept = await screenshot(width, height);
    await save('home-v2-390x844-dark.png', concept);
    const fullHeight = await evaluate(`(() => {
      document.documentElement.classList.add('is-full');
      return Math.ceil(document.querySelector('.device').getBoundingClientRect().height);
    })()`);
    await viewport(width, fullHeight);
    await save('home-v2-full-content.png', await screenshot(width, fullHeight));

    const v1 = (await readFile(join(dir, '../home-v1/home-v1-390x844-dark.png'))).toString('base64');

    await send('Page.navigate', { url: 'about:blank' });
    await pause(100);
    const comparison = await evaluate(`(async () => {
      const canvas = document.createElement('canvas');
      canvas.width = 836;
      canvas.height = 912;
      const context = canvas.getContext('2d');
      const font = new FontFace('Archivo', 'url(${await fontDataUrl()})', { weight: '100 900' });
      document.fonts.add(await font.load());
      context.fillStyle = '#202634';
      context.fillRect(0, 0, canvas.width, canvas.height);
      context.fillStyle = '#f7f9ff';
      context.font = '750 16px Archivo';
      context.fillText('GridView · Home V1', 18, 28);
      context.fillText('GridView · Home V2', 428, 28);
      context.fillStyle = '#bec8da';
      context.font = '450 13px Archivo';
      context.fillText('Same mock weekend · 390 × 844 per screen', 18, 893);
      for (const [png, x] of [[${JSON.stringify(v1)}, 18], [${JSON.stringify(concept)}, 428]]) {
        const image = new Image();
        image.src = 'data:image/png;base64,' + png;
        await image.decode();
        context.drawImage(image, x, 34);
      }
      return canvas.toDataURL().split(',')[1];
    })()`);
    await save('home-v1-vs-home-v2.png', comparison);
    console.log({ ...checked, fullHeight, comparison: '836 × 912' });
  } finally {
    ws?.close();
    if (chrome.pid && chrome.exitCode === null) {
      chrome.kill();
      await once(chrome, 'exit');
    }
    await rm(profile, { recursive: true, force: true, maxRetries: 10, retryDelay: 200 });
  }
}

await capture();
