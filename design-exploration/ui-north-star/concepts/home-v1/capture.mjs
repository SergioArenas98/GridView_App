import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { setTimeout as pause } from 'node:timers/promises';

const dir = fileURLToPath(new URL('.', import.meta.url));
const root = resolve(dir, '../../../..');
const baselinePrototype = join(root, 'design-exploration/prototypes/primer-v2/cross-screen-refinement/cross-theme-54b/home-dark-inset.html');
const art = join(root, 'design-exploration/art-direction/references');
const font = join(root, 'assets/fonts/archivo/Archivo-Variable.ttf');
const mark = join(root, 'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png');
const width = 390;
const height = 844;

const outline = `
  M32 897 L48 890 L49 865 L95 822 L127 836 L129 794 L141 769 163 747 194 735 234 731
  Q250 734 259 753 L270 769 L319 751 355 738 365 728 365 708 374 701 401 701 404 713
  L424 714 432 691 424 687 427 681 Q451 670 478 668 L512 666 550 669 557 658 544 650
  L549 632 567 628 566 620 552 617 550 613 569 607 581 610 594 610 606 616 601 621
  L581 623 582 628 617 626 630 631 675 647 676 602 703 591 713 591 721 597 768 598
  L797 602 848 596 864 590 870 591 874 598 888 595 Q902 595 900 619 L897 624 902 624
  L883 681 892 686 903 697 Q931 712 933 757 Q936 796 915 818 Q897 833 864 828 L837 818
  L823 815 801 824 790 832 759 844 738 851 710 851 681 864 638 876 577 877 Q573 910 553 932
  Q529 952 494 944 L461 937 461 947 433 956 414 964 390 961 376 953 354 949 300 944
  L251 939 218 935 165 934 129 929 101 916 77 905 54 903Z
  M714 638 L747 645 741 662 722 650Z
  M777 648 L801 651 799 668 785 675Z
  M148 832 L178 821 178 839 164 855 151 852 146 843Z
  M254 867 L273 853 303 853 327 858 306 861 273 877 245 887Z
  M314 836 L333 822 358 826 371 837 348 834Z`;

async function dataUrl(path, media = 'image/png') {
  return `data:${media};base64,${(await readFile(path)).toString('base64')}`;
}

async function extractAssets(evaluate) {
  const [car, track, logo] = await Promise.all([
    dataUrl(join(art, 'cars_first_approved_composite.png')),
    dataUrl(join(art, 'circuit_simple_approved_layout.png')),
    dataUrl(mark),
  ]);
  const assets = await evaluate(`(async () => {
    async function crop(source, x, y, w, h, shape, removeMatte) {
      const image = new Image();
      image.src = source;
      await image.decode();
      const canvas = document.createElement('canvas');
      canvas.width = w;
      canvas.height = h;
      const context = canvas.getContext('2d');
      context.translate(-x, -y);
      if (shape) context.clip(new Path2D(shape), 'evenodd');
      context.drawImage(image, 0, 0);
      if (removeMatte) {
        const pixels = context.getImageData(0, 0, w, h);
        const rgba = pixels.data;
        for (let i = 0; i < rgba.length; i += 4) {
          const peak = Math.max(rgba[i], rgba[i + 1], rgba[i + 2]);
          rgba[i + 3] *= Math.min(1, Math.max(0, (peak - 18) / 135));
        }
        context.putImageData(pixels, 0, 0);
      }
      return canvas.toDataURL().split(',')[1];
    }
    return {
      'ferrari-concept.png': await crop(${JSON.stringify(car)}, 22, 586, 920, 385, ${JSON.stringify(outline)}),
      'track-concept.png': await crop(${JSON.stringify(track)}, 51, 106, 798, 264),
      'gridview-mark.png': await crop(${JSON.stringify(logo)}, 98, 157, 236, 118, null, true),
    };
  })()`);
  await mkdir(join(dir, 'assets'), { recursive: true });
  await Promise.all(Object.entries(assets).map(([name, png]) => writeFile(join(dir, 'assets', name), Buffer.from(png, 'base64'))));
}

function comparisonBaseline(status, fontSource) {
  return `(() => {
    const text = (selector, value) => { document.querySelector(selector).textContent = value; };
    const style = document.createElement('style');
    style.textContent = \`
      @font-face { font-family: Archivo; src: url('${fontSource}') format('truetype'); font-weight: 100 900; font-stretch: 62% 125%; }
      .baseline-status { height: 28px; padding: 0 19px 0 22px; display: flex; align-items: center; justify-content: space-between; font: 650 13px Archivo, sans-serif; }
      .tabbar { bottom: 20px; background: #101113; }
      .baseline-gesture { position: fixed; z-index: 10; bottom: 0; left: 0; right: 0; height: 20px; display: grid; place-items: center; background: #101113; }
      .baseline-gesture span { width: 108px; height: 4px; border-radius: 3px; background: #e8edf8; }
    \`;
    document.head.append(style);
    document.body.insertAdjacentHTML('afterbegin', ${JSON.stringify(status.replace('status-bar', 'baseline-status'))});
    document.body.insertAdjacentHTML('beforeend', '<div class="baseline-gesture"><span></span></div>');
    text('.freshness', 'Mock data');
    text('.hero__when', 'July 24–26');
    text('.hero__round-num', '13');
    text('.hero__name', 'Belgian Grand Prix');
    text('.hero__circuit', 'Circuit de Spa-Francorchamps');
    const eventChip = document.querySelector('.hero .chip');
    eventChip.textContent = 'Upcoming';
    eventChip.classList.replace('chip--unknown', 'chip--scheduled');
    const sprint = eventChip.cloneNode();
    sprint.textContent = 'Sprint weekend';
    sprint.classList.replace('chip--scheduled', 'chip--context');
    eventChip.after(sprint);
    const sessionFixture = [
      ['Practice 1', '10:30', 'Friday, July 24, 2026'],
      ['Sprint Qualifying', '14:30', 'Friday, July 24, 2026'],
      ['Sprint', '10:00', 'Saturday, July 25, 2026'],
    ];
    const list = document.querySelector('.session-list');
    const row = list.firstElementChild;
    list.replaceChildren(...sessionFixture.map(([name, time, date], index) => {
      const item = row.cloneNode(true);
      if (index > 0) {
        item.querySelector('.session__focus').remove();
        item.querySelector('.session').classList.remove('session--focus');
      }
      item.querySelector('.session__name').textContent = name;
      item.querySelector('.session__time .num').textContent = time;
      item.querySelector('.session__zone').textContent = 'UTC';
      item.querySelector('.session__date').textContent = date;
      const chip = item.querySelector('.session__status');
      chip.textContent = 'Scheduled';
      chip.classList.replace('chip--unknown', 'chip--scheduled');
      return item;
    }));
    text('.sessions__tz', 'Your time zone: UTC');
    text('.leader__points .num', '210.5');
    text('.leader__name', 'Max Verstappen');
    text('.leader__team', 'Red Bull');
    text('.leader + .leader .leader__points .num', '390.5');
    text('.result__event', 'Italian Grand Prix');
    text('.result__meta', 'Round 12 · Autodromo Nazionale Monza');
    text('.result__mark', '12');
    text('.result__driver', 'Max Verstappen');
    text('.result__team', 'Red Bull');
  })()`;
}

async function capture() {
  const chromePath = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
  const profile = await mkdtemp(join(dir, '.capture-profile-'));
  const chrome = spawn(chromePath, [
    '--headless=new', '--remote-debugging-port=0', '--hide-scrollbars', '--force-color-profile=srgb',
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
    await extractAssets(evaluate);
    await viewport(width, height);
    await open(join(dir, 'index.html'));
    await evaluate('document.fonts.ready.then(() => Promise.all([...document.images].map((image) => image.decode())))');
    const status = await evaluate('document.querySelector(".status-bar").outerHTML');
    const checked = await evaluate(`(() => {
      const tabs = [...document.querySelectorAll('.tab')];
      const rail = document.querySelector('.bottom').getBoundingClientRect();
      const next = document.querySelector('.is-next').getBoundingClientRect();
      if (innerWidth !== 390 || innerHeight !== 844 || !document.fonts.check('750 26px Archivo')
          || tabs.length !== 4 || !tabs.every(t => t.clientWidth === t.scrollWidth)
          || next.bottom > rail.top || rail.bottom !== 844) throw new Error('Home viewport check failed');
      return { width: innerWidth, height: innerHeight, navigationTop: rail.top, firstSessionBottom: next.bottom };
    })()`);
    const concept = await screenshot(width, height);
    await save('home-v1-390x844-dark.png', concept);
    const fullHeight = await evaluate(`(() => {
      document.documentElement.classList.add('is-full');
      return Math.ceil(document.querySelector('.device').getBoundingClientRect().height);
    })()`);
    await viewport(width, fullHeight);
    await save('home-v1-full-content.png', await screenshot(width, fullHeight));

    await viewport(width, height);
    await open(baselinePrototype);
    await evaluate(comparisonBaseline(status, await dataUrl(font, 'font/ttf')));
    await evaluate('document.fonts.ready.then(() => true)');
    const primer = await screenshot(width, height);

    await send('Page.navigate', { url: 'about:blank' });
    await pause(100);
    const comparison = await evaluate(`(async () => {
      const canvas = document.createElement('canvas');
      canvas.width = 836;
      canvas.height = 912;
      const context = canvas.getContext('2d');
      const font = new FontFace('Archivo', 'url(${await dataUrl(font, 'font/ttf')})', { weight: '100 900' });
      document.fonts.add(await font.load());
      context.fillStyle = '#202634';
      context.fillRect(0, 0, canvas.width, canvas.height);
      context.fillStyle = '#f7f9ff';
      context.font = '750 16px Archivo';
      context.fillText('Primer V2 · HTML reference', 18, 28);
      context.fillText('GridView · Home v1', 428, 28);
      context.fillStyle = '#bec8da';
      context.font = '450 13px Archivo';
      context.fillText('Same mock weekend · 390 × 844 per screen', 18, 893);
      for (const [png, x] of [[${JSON.stringify(primer)}, 18], [${JSON.stringify(concept)}, 428]]) {
        const image = new Image();
        image.src = 'data:image/png;base64,' + png;
        await image.decode();
        context.drawImage(image, x, 34);
      }
      return canvas.toDataURL().split(',')[1];
    })()`);
    await save('home-v1-vs-primer-v2.png', comparison);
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
