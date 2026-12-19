#!/usr/bin/env node
'use strict';

// Public GitHub installer. No dependencies, install hooks or administrator rights.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { execFileSync, spawn } = require('node:child_process');
const version = require('./package.json').version;
const windowsSHA = '746faf51477f7868154cd83d70d055979306b914b4149ef14ad96bccb6ccde87';
const digest = data => createHash('sha256').update(data).digest('hex');

async function windows(mode) {
  if (Number(os.release().split('.')[0]) < 10 || !process.env.LOCALAPPDATA) {
    throw Error('请使用 Windows 10 / 11 桌面环境。');
  }
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'deskcat-'));
  const dir = path.join(process.env.LOCALAPPDATA, 'Programs', 'DeskCat', version);
  const target = path.join(dir, 'DeskCat.exe');
  const archive = path.join(tmp, 'DeskCat.zip');
  const exe = path.join(tmp, 'app', 'DeskCat.exe');
  try {
    const url = 'https://github.com/startupilo-creat/DeskCat/releases/download/v' + version + '/DeskCat-Windows.zip';
    const response = await fetch(url, { signal: AbortSignal.timeout(90000) });
    if (!response.ok || !response.url.startsWith('https://')) throw Error('下载失败 · HTTP ' + response.status);
    const zip = Buffer.from(await response.arrayBuffer());
    if (digest(zip) !== windowsSHA) throw Error('安装包 SHA-256 不匹配，已停止。');
    fs.writeFileSync(archive, zip, { flag: 'wx' });
    const shell = path.join(process.env.SystemRoot, 'System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe');
    execFileSync(shell, ['-NoLogo', '-NoProfile', '-NonInteractive', '-Command',
      "Expand-Archive -LiteralPath .\\DeskCat.zip -DestinationPath .\\app -ErrorAction Stop"
    ], { cwd: tmp, stdio: 'inherit' });
    const expected = digest(fs.readFileSync(exe));
    console.log('DeskCat ' + version + ' · Windows SHA-256 OK');
    if (mode === '--check') return;
    fs.mkdirSync(dir, { recursive: true });
    if (fs.lstatSync(dir).isSymbolicLink()) throw Error('目标目录是链接，请手动安装。');
    try {
      fs.copyFileSync(exe, target, fs.constants.COPYFILE_EXCL);
    } catch (err) {
      if (err.code !== 'EEXIST') throw err;
    }
    if (!fs.lstatSync(target).isFile() || digest(fs.readFileSync(target)) !== expected) {
      throw Error('目标位置已有不同文件，未覆盖。');
    }
    console.log('已安装 · ' + target);
    if (mode !== '--no-open') {
      const app = spawn(target, [], { detached: true, stdio: 'ignore', cwd: dir });
      await new Promise((resolve, reject) => {
        app.once('error', reject);
        app.once('spawn', () => { app.unref(); resolve(); });
      });
    }
  } finally {
    fs.rmSync(tmp, { force: true, recursive: true });
  }
}

async function main(args) {
  const mode = args[0];
  if (mode === '--help' || mode === '-h') {
    console.log('DeskCat · --check 仅校验 | --no-open 安装但不启动 | 不带参数安装并启动');
    return;
  }
  if (mode === '--version') return console.log(version);
  if (args.length > 1 || (args.length && !['--check', '--no-open'].includes(mode))) {
    throw Error('参数无效，请使用 --help 查看用法。');
  }
  if (process.platform === 'win32') return windows(mode);
  if (process.platform !== 'darwin') throw Error('同桌猫支持 Windows 10 / 11 和 macOS 13+，请在本机终端执行。');
  const zip = path.join(__dirname, 'DeskCat-macOS-universal.zip');
  const params = [path.join(__dirname, 'install.sh'), ...args, '--file', zip];
  execFileSync('/bin/bash', params, { stdio: 'inherit' });
}
main(process.argv.slice(2)).catch(err => {
  console.error('同桌猫 · ' + err.message);
  process.exitCode = 1;
});
