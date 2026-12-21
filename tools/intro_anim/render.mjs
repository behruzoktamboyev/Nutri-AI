#!/usr/bin/env node
// Deterministic frame renderer for Nutri AI intro showcase (Plan B, 750 frames / 25s).
// Launches an isolated headless Cromite, drives window.seekToFrame(i) over CDP,
// and writes PNG frames into tools/intro_anim/frames (or a custom --out dir).

import { spawn } from 'node:child_process';
import { mkdir, writeFile, rm } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = __dirname;
const CHROME = existsSync('/usr/lib/cromite/cromite') ? '/usr/lib/cromite/cromite' : '/usr/bin/cromite';
const PORT = Number(process.env.CDP_PORT || 9333);
const W = 1080;
const H = 1920;
const TOTAL = 750;

function parseArgs(argv) {
  const args = { out: path.join(ROOT, 'frames'), frames: null, html: path.join(ROOT, 'scene.html') };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--out') args.out = path.resolve(argv[++i]);
    else if (a === '--html') args.html = path.resolve(argv[++i]);
    else if (a === '--frames') args.frames = argv[++i].split(',').map((v) => Number(v.trim())).filter(Number.isFinite);
  }
  return args;
}

const args = parseArgs(process.argv.slice(2));
const frameList = args.frames && args.frames.length ? args.frames : Array.from({ length: TOTAL }, (_, i) => i);

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

class CDP {
  constructor(wsUrl) {
    this.ws = new WebSocket(wsUrl);
    this.nextId = 1;
    this.pending = new Map();
    this.listeners = new Map();
    this.ws.addEventListener('message', (ev) => {
      const msg = JSON.parse(typeof ev.data === 'string' ? ev.data : Buffer.from(ev.data).toString('utf8'));
      if (msg.id && this.pending.has(msg.id)) {
        const { resolve, reject } = this.pending.get(msg.id);
        this.pending.delete(msg.id);
        if (msg.error) reject(new Error(`${msg.error.message || 'CDP error'}`));
        else resolve(msg.result);
      } else if (msg.method) {
        const arr = this.listeners.get(msg.method);
        if (arr) arr.forEach((fn) => fn(msg.params || {}));
      }
    });
  }
  open() {
    return new Promise((resolve, reject) => {
      this.ws.addEventListener('open', () => resolve(), { once: true });
      this.ws.addEventListener('error', (e) => reject(new Error('WebSocket connect failed: ' + (e.message || 'error'))), { once: true });
    });
  }
  send(method, params = {}) {
    const id = this.nextId++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.ws.send(JSON.stringify({ id, method, params }));
    });
  }
  on(method, fn) {
    if (!this.listeners.has(method)) this.listeners.set(method, []);
    this.listeners.get(method).push(fn);
  }
  close() {
    try { this.ws.close(); } catch {}
  }
}

async function waitForEndpoint(url, timeoutMs = 15000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const res = await fetch(url);
      if (res.ok) return await res.json();
    } catch {}
    await sleep(150);
  }
  throw new Error('Timed out waiting for Chrome DevTools endpoint at ' + url);
}

async function main() {
  await mkdir(args.out, { recursive: true });
  const userDataDir = `/tmp/opencode/nutri_intro_chrome_${process.pid}`;
  const chromeArgs = [
    '--headless=new',
    '--hide-scrollbars',
    '--force-device-scale-factor=1',
    '--force-color-profile=srgb',
    `--window-size=${W},${H}`,
    `--remote-debugging-port=${PORT}`,
    `--user-data-dir=${userDataDir}`,
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-extensions',
    '--disable-sync',
    '--disable-dev-shm-usage',
    '--disable-background-networking',
    '--disable-background-timer-throttling',
    '--disable-backgrounding-occluded-windows',
    '--disable-renderer-backgrounding',
    '--metrics-recording-only',
    '--allow-file-access-from-files',
    '--no-sandbox',
    'about:blank'
  ];

  const child = spawn(CHROME, chromeArgs, { stdio: ['ignore', 'ignore', 'pipe'] });
  let chromeErr = '';
  child.stderr.on('data', (d) => { chromeErr += d.toString(); });

  let cdp = null;
  let browserCdp = null;
  try {
    const version = await waitForEndpoint(`http://127.0.0.1:${PORT}/json/version`);
    const browserWs = version.webSocketDebuggerUrl;
    if (browserWs) {
      browserCdp = new CDP(browserWs);
      await browserCdp.open();
    }

    // Create a fresh page target via CDP (reliable across Chromium versions).
    let pageWs = null;
    if (browserCdp) {
      const t = await browserCdp.send('Target.createTarget', { url: 'about:blank' });
      const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
      const target = list.find((x) => x.id === t.targetId) || list.find((x) => x.type === 'page');
      pageWs = target.webSocketDebuggerUrl;
    }
    if (!pageWs) {
      const list = await (await fetch(`http://127.0.0.1:${PORT}/json/list`)).json();
      const target = list.find((x) => x.type === 'page');
      pageWs = target.webSocketDebuggerUrl;
    }

    cdp = new CDP(pageWs);
    await cdp.open();
    await cdp.send('Page.enable');
    await cdp.send('Runtime.enable');
    await cdp.send('Emulation.setDeviceMetricsOverride', {
      width: W, height: H, deviceScaleFactor: 1, mobile: false,
      screenWidth: W, screenHeight: H
    });
    await cdp.send('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 1 } });

    const loaded = new Promise((resolve) => cdp.on('Page.loadEventFired', resolve));
    const fileUrl = 'file://' + encodeURI(args.html).replace(/#/g, '%23');
    await cdp.send('Page.navigate', { url: fileUrl });
    await Promise.race([loaded, sleep(8000)]);

    // Wait until fonts and images are fully ready.
    const ready = await cdp.send('Runtime.evaluate', {
      expression: 'window.__ready',
      awaitPromise: true,
      returnByValue: true
    });
    if (ready.exceptionDetails) {
      throw new Error('scene __ready failed: ' + JSON.stringify(ready.exceptionDetails));
    }

    // Optional calibration / sanity check
    const info = await cdp.send('Runtime.evaluate', {
      expression: '({total: window.__TOTAL_FRAMES__, fps: window.__FPS__, fonts: Array.from(document.fonts).map(f => f.family + ":" + f.status), size: [window.innerWidth, window.innerHeight]})',
      returnByValue: true
    });
    console.log('scene ready:', JSON.stringify(info.result?.value));

    const t0 = Date.now();
    for (let idx = 0; idx < frameList.length; idx++) {
      const f = frameList[idx];
      const seekExpr = `window.seekToFrame(${f}); new Promise((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve(true))))`;
      const sr = await cdp.send('Runtime.evaluate', { expression: seekExpr, awaitPromise: true, returnByValue: true });
      if (sr.exceptionDetails) throw new Error('seek failed at frame ' + f + ': ' + JSON.stringify(sr.exceptionDetails));
      const shot = await cdp.send('Page.captureScreenshot', {
        format: 'png',
        fromSurface: true,
        captureBeyondViewport: false,
        clip: { x: 0, y: 0, width: W, height: H, scale: 1 }
      });
      const buf = Buffer.from(shot.data, 'base64');
      if (!buf || buf.length < 1000) throw new Error('Empty screenshot for frame ' + f);
      const outPath = path.join(args.out, String(f).padStart(4, '0') + '.png');
      await writeFile(outPath, buf);
      if ((idx + 1) % 12 === 0 || idx === frameList.length - 1) {
        const elapsed = ((Date.now() - t0) / 1000).toFixed(1);
        console.log(`frame ${f} (${idx + 1}/${frameList.length}) — ${elapsed}s`);
      }
    }
  } catch (err) {
    console.error('RENDER FAILED:', err.message);
    if (chromeErr) console.error('chrome stderr (tail):\n' + chromeErr.split('\n').slice(-20).join('\n'));
    process.exitCode = 1;
  } finally {
    try { if (cdp) cdp.close(); } catch {}
    try { if (browserCdp) { await browserCdp.send('Browser.close'); browserCdp.close(); } } catch {}
    await sleep(300);
    if (!child.killed && child.exitCode === null) {
      try { child.kill('SIGTERM'); } catch {}
      await sleep(400);
      if (child.exitCode === null) { try { child.kill('SIGKILL'); } catch {} }
    }
    try { await rm(userDataDir, { recursive: true, force: true }); } catch {}
  }
}

main();
