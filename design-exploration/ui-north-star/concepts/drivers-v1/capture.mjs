import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { setTimeout as pause } from 'node:timers/promises';

const dir = fileURLToPath(new URL('.', import.meta.url));
const alonsoSource = resolve(dir, '../../../art-direction/references/driver_alonso_canonical_visual.png');
const width = 390;
const height = 844;

// Trace the approved illustration's outer edge in source-pixel coordinates.
const alonsoOutline = `
  M690 74 L722 78 856 143 879 178 895 259 960 286 990 349 959 383 891 409
  L912 417 922 439 950 441 935 461 906 476 916 504 910 534 896 513 879 548
  L867 549 864 612 862 640 849 665 828 721 852 755 853 796 932 843 953 861 1035 873
  L1124 915 1101 979 1004 1028 893 1120 760 1139 663 1143 542 1128 437 1115 356 1085
  L300 1049 264 1027 185 993 149 935 128 904 278 828 315 830 352 803 414 785 415 750
  L441 725 461 681 479 668 494 663 474 653 461 629 445 651 441 679 423 635 397 646
  L400 597 362 556 389 550 420 520 431 507 407 514 388 529 382 495 354 482 375 474
  L350 461 334 459 360 438 383 439 379 425 374 394 404 404 414 402 399 332 406 316
  L407 270 451 200 474 190 477 177 518 122 604 89 645 94 Z`;

async function createAlonsoCutout(evaluate) {
  const source = (await readFile(alonsoSource)).toString('base64');
  const cutout = await evaluate(`(async () => {
    const image = new Image();
    image.src = 'data:image/png;base64,${source}';
    await image.decode();
    const canvas = document.createElement('canvas');
    canvas.width = 1014;
    canvas.height = 1088;
    const context = canvas.getContext('2d');
    context.translate(-120, -64);
    context.clip(new Path2D(${JSON.stringify(alonsoOutline)}));
    context.drawImage(image, 0, 0);
    return canvas.toDataURL().split(',')[1];
  })()`);
  await writeFile(join(dir, 'assets/alonso-concept-cutout.png'), Buffer.from(cutout, 'base64'));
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
    await createAlonsoCutout(evaluate);
    await viewport(width, height);
    await open(join(dir, 'index.html'));
    await evaluate('document.fonts.ready.then(() => Promise.all([...document.images].map((image) => image.decode())))');
    const checked = await evaluate(`(() => {
      const tabs = [...document.querySelectorAll('.tab')];
      const rail = document.querySelector('.bottom').getBoundingClientRect();
      const secondCard = document.querySelectorAll('.card')[1].getBoundingClientRect();
      const lastVisibleRow = document.querySelectorAll('.row')[1].getBoundingClientRect();
      if (innerWidth !== 390 || innerHeight !== 844 || !document.fonts.check('750 29px Archivo')
          || tabs.length !== 4 || tabs.some(tab => tab.scrollWidth > tab.clientWidth)
          || lastVisibleRow.bottom > rail.top || rail.bottom !== 844) {
        throw new Error('Drivers viewport or navigation did not fit');
      }
      return { width: innerWidth, height: innerHeight, twoFullPortraits: secondCard.bottom < rail.top,
        visibleRankFourBottom: lastVisibleRow.bottom, navigationTop: rail.top };
    })()`);
    await save('drivers-v1-390x844-dark.png', await screenshot(width, height));

    const fullHeight = await evaluate(`(() => {
      document.documentElement.classList.add('is-full');
      return Math.ceil(document.querySelector('.device').getBoundingClientRect().height);
    })()`);
    await viewport(width, fullHeight);
    await save('drivers-v1-full-content.png', await screenshot(width, fullHeight));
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
