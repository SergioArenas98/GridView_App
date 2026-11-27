import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { setTimeout as pause } from 'node:timers/promises';

const dir = fileURLToPath(new URL('.', import.meta.url));
const composite = resolve(dir, '../../../art-direction/references/cars_first_approved_composite.png');
const width = 390;
const height = 844;

// Alpha mask traced from the Aston Martin in the top-left of the composite.
const astonOutline = `
  M23 411 L39 403 38 379 94 335 119 344 122 320 130 280
  Q141 251 174 239 Q194 227 216 233 Q251 235 264 270
  L297 261 323 245 325 219 321 216 320 206 324 201 356 203 357 213 373 218
  L411 218 429 191 420 184 421 176 443 166 Q472 160 507 163 L534 164
  Q528 151 531 140 L536 130 551 124 551 113 533 109 533 102 552 97 574 96
  L591 99 604 106 595 111 578 113 577 122 613 125 631 122 630 109 665 94
  L691 86 706 87 716 89 782 90 811 89 824 86 835 92 835 106 860 95 870 92
  L878 96 878 121 888 119 885 140 870 176 887 179 902 183 915 197
  Q933 221 930 273 Q929 311 909 322 Q893 330 862 327 L828 322 813 316
  L777 328 747 340 724 345 687 359 665 369 632 381 599 391 566 391
  Q556 426 534 441 Q519 455 497 453 L457 450 458 458 394 478 373 474 373 467
  L338 468 282 458 244 446 168 452 137 449 98 438 58 419 38 421 Z
  M729 133 L750 132 743 163 726 175 719 165 Z
  M248 318 L271 287 302 282 265 308 Z
  M255 359 L297 339 310 338 289 354 271 363 Z
  M315 354 L337 328 372 326 364 343 343 360 Z
`;

async function createAstonCutout(evaluate) {
  const source = (await readFile(composite)).toString('base64');
  const cutout = await evaluate(`(async () => {
    const image = new Image();
    image.src = 'data:image/png;base64,${source}';
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = 924;
    canvas.height = 400;
    const context = canvas.getContext('2d');
    context.translate(-15, -81);
    context.clip(new Path2D(${JSON.stringify(astonOutline)}), 'evenodd');
    context.drawImage(image, 0, 0);
    return canvas.toDataURL().split(',')[1];
  })()`);
  await writeFile(join(dir, 'assets/aston-martin-concept.png'), Buffer.from(cutout, 'base64'));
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
    await createAstonCutout(evaluate);
    await viewport(width, height);
    await open(join(dir, 'index.html'));
    await evaluate('document.fonts.ready.then(() => Promise.all([...document.images].map((image) => image.decode())))');
    const checked = await evaluate(`(() => {
      const tabs = [...document.querySelectorAll('.tab')];
      const cards = [...document.querySelectorAll('.card')];
      const rail = document.querySelector('.bottom').getBoundingClientRect();
      const boxes = cards.map(card => card.getBoundingClientRect());
      const visibleCards = boxes.filter(box => box.bottom <= rail.top).length;
      if (innerWidth !== 390 || innerHeight !== 844 || !document.fonts.check('750 29px Archivo')
          || tabs.length !== 4 || tabs.some(tab => tab.scrollWidth > tab.clientWidth)
          || rail.bottom !== 844 || cards.length !== 7 || visibleCards !== 3
          || boxes.some(box => box.height !== boxes[0].height || box.width !== boxes[0].width)) {
        throw new Error('Constructors viewport, card structure or navigation did not fit');
      }
      return { width: innerWidth, height: innerHeight, cards: cards.length,
        cardHeight: boxes[0].height, visibleCards, navigationTop: rail.top };
    })()`);
    await save('constructors-v1-390x844-dark.png', await screenshot(width, height));

    const fullHeight = await evaluate(`(() => {
      document.documentElement.classList.add('is-full');
      return Math.ceil(document.querySelector('.device').getBoundingClientRect().height);
    })()`);
    await viewport(width, fullHeight);
    await save('constructors-v1-full-content.png', await screenshot(width, fullHeight));
    console.log({ ...checked, fullHeight });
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
