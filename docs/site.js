import { bindMenu } from './menu.js';
import { bindTooltips } from './tooltip.js';

bindTooltips('.more [aria-label]:not([role="menu"]), .quick button');
const byId = id => document.getElementById(id);
const repo = 'https://github.com/sinhong2011/dracula';
const unixPath = 'export PATH="$HOME/.local/opt/dracula/0.6.0/bin:$PATH"';
const prefix = 'install --prefix "$HOME/.local/opt/dracula/0.6.0"';
const platforms = {
  windows: [byId('shell').textContent, byId('downloadCode').textContent, byId('installCode').textContent, byId('native').textContent],
  mac: ['Download and verify · Apple silicon', [
    'base=' + repo + '/releases/download/v0.6.0',
    'kit=dracula-0.6.0-macos-arm64.tar.gz',
    'curl -fLO "$base/$kit" &&',
    'curl -fLO "$base/$kit.sha256" &&',
    'shasum -a 256 -c "$kit.sha256"'
  ].join('\n'), [
    'shasum -a 256 -c "$kit.sha256" &&',
    'tar -xzf "$kit" &&',
    './dracula/bin/dracula ' + prefix + ' &&',
    unixPath + ' &&',
    'dracula --version'
  ].join('\n'), 'Install the Xcode Command Line Tools with xcode-select --install. In a native arm64 terminal, verify the download before installing.'],
  linux: ['Build from source · Linux x64', [
    'git clone --branch v0.6.0 --depth 1 ' + repo + '.git',
    'cd dracula/cli',
    'blood build dracula_cli.main --release --frozen -o ../dracula'
  ].join('\n'), ['../dracula ' + prefix, unixPath, 'cd ../..', 'dracula --version'].join('\n'),
    'Install Clang 19 or newer, wgpu-native 29, Vulkan and the desktop development libraries. See the Linux prerequisites below.']
};
function chooseOS(os) {
  const [shell, download, command, native] = platforms[os];
  byId('shell').textContent = shell;
  byId('native').textContent = native;
  byId('downloadCode').textContent = download;
  byId('installCode').textContent = command;
  byId('review').href = os === 'linux' ? repo + '/blob/main/docs/linux.md' : 'guide/installation/';
  byId('review').textContent = os === 'linux' ? 'Linux prerequisites ↗' : 'Installation and upgrade guide ↗';
  for (const button of document.querySelectorAll('[data-os]')) {
    button.setAttribute('aria-pressed', String(os === button.dataset.os));
  }
}
for (const button of document.querySelectorAll('[data-os]')) {
  button.onclick = () => chooseOS(button.dataset.os);
}
if (/Macintosh/.test(navigator.userAgent)) chooseOS('mac');
else if (/Linux x86_64/.test(navigator.userAgent)) chooseOS('linux');

const templates = {
  minimal: ['Counter', 'minimal', 'minimal', byId('detail').textContent],
  starter: ['MyTasks', 'starter', 'starter-en-dark', 'A session-only task list. Try composing Chinese text, switching themes and copying a task.'],
  sidebar: ['Journal', 'sidebar', 'sidebar', 'A trail journal with animated navigation and a separate progress value for each trail.'],
  dashboard: ['Focus', 'dashboard', 'dashboard', 'A focus log with a weekly chart and a live progress summary.'],
  'multi-window': ['ColorDesk', 'multi_window', 'multi-window', 'A color picker with a floating panel that shares state with the main window.'],
  tray: ['MyTimer', 'traydemo', '', 'A localized utility for the Windows tray and macOS menu bar. Click the icon to restore the window or right-click for the menu.']
};
const choices = document.querySelectorAll('#choices button');
for (const button of choices) {
  button.setAttribute('aria-pressed', String(button.textContent === 'minimal'));
  button.onclick = () => {
    const name = button.textContent;
    const [project, folder, image, detail] = templates[name];
    for (const choice of choices) choice.setAttribute('aria-pressed', String(choice === button));
    byId('detail').textContent = detail;
    byId('createCode').textContent = 'dracula new ' + project + ' --template ' + name + ' --run';
    byId('templateLink').href = repo + '/blob/main/examples/' + folder + '/main.blood';
    const preview = byId('templateImage');
    preview.hidden = !image;
    byId('trayCode').hidden = Boolean(image);
    if (image) {
      const asset = name === 'starter' ? 'starter-en-' + document.documentElement.dataset.theme : image;
      preview.src = 'images/' + asset + '.png';
      preview.alt = detail;
    } else {
      byId('trayCode').textContent = 'let tray = dracula.tray.open(\n    TITLE, show_label(lang), quit_label(lang)\n)\ndefer { if tray { dracula.tray.close() } }';
    }
  };
}


const scheme = matchMedia('(prefers-color-scheme: dark)');
const toggle = byId('theme');
let preferred;
function readPreference() {
  try { preferred = localStorage.getItem('dracula-theme'); } catch {}
  if (preferred !== 'dark' && preferred !== 'light') preferred = null;
  applyTheme();
}
function applyTheme() {
  const theme = preferred || (scheme.matches ? 'dark' : 'light');
  document.documentElement.dataset.theme = theme;
  toggle.ariaLabel = 'Switch to ' + (theme === 'dark' ? 'light' : 'dark') + ' mode';
  if (byId('templateImage').src.includes('starter-en-')) {
    byId('templateImage').src = 'images/starter-en-' + theme + '.png';
  }
}
readPreference();
window.addEventListener('pageshow', readPreference);
window.addEventListener('storage', readPreference);
scheme.addEventListener('change', applyTheme);
toggle.onclick = () => {
  preferred = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  try { localStorage.setItem('dracula-theme', preferred); } catch {}
  applyTheme();
};

const menu = byId('menu');
bindMenu(byId('language'));
function setMenu(open) {
  byId('navLinks').classList.toggle('expanded', open);
  menu.setAttribute('aria-expanded', String(open));
}
document.addEventListener('click', event => {
  const open = menu.contains(event.target) && menu.getAttribute('aria-expanded') !== 'true';
  setMenu(open);
  if (open && !event.detail) byId('navLinks').querySelector('a').focus();
});
document.addEventListener('keydown', event => {
  if (event.key !== 'Escape') return;
  if (menu.getAttribute('aria-expanded') === 'true') {
    setMenu(false);
    menu.focus();
  }
});
const sections = [...document.querySelectorAll('.chapters section')];
let currentSection;
function markPosition() {
  byId('masthead').classList.toggle('solid', scrollY > 32);
  let active = sections[0];
  for (const section of sections) if (section.getBoundingClientRect().top < 135) active = section;
  if (scrollY + innerHeight >= document.documentElement.scrollHeight - 4) active = sections.at(-1);
  if (active === currentSection) return;
  currentSection = active;
  for (const link of document.querySelectorAll('.toc a[href^="#"]')) {
    if (link.hash === '#' + active.id) link.setAttribute('aria-current', 'location');
    else link.removeAttribute('aria-current');
  }
}
markPosition();
window.addEventListener('scroll', markPosition, { passive: true });

const copyGuide = byId('copyGuide');
if (navigator.clipboard && window.ClipboardItem) {
  copyGuide.hidden = false;
  copyGuide.onclick = async () => {
    copyGuide.disabled = true;
    try {
      // Start the clipboard write during the click, including on Safari.
      const guide = fetch('llms-full.txt').then(async response => {
        if (!response.ok) throw Error('Guide unavailable');
        return new Blob([await response.text()], { type: 'text/plain' });
      });
      await navigator.clipboard.write([new ClipboardItem({ 'text/plain': guide })]);
      copyGuide.textContent = 'Copied';
    } catch {
      copyGuide.textContent = 'Open full text to copy';
    }
    setTimeout(() => {
      copyGuide.textContent = 'Copy full guide';
      copyGuide.disabled = false;
    }, 1800);
  };
}

for (const button of document.querySelectorAll('[data-copy]')) {
  let timeout;
  button.onclick = async () => {
    const block = byId(button.dataset.copy);
    let feedback = 'Copied';
    try {
      await navigator.clipboard.writeText(block.textContent);
    } catch {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(block);
      selection.removeAllRanges();
      selection.addRange(range);
      feedback = 'Selected';
    }
    clearTimeout(timeout);
    const iconOnly = Boolean(button.querySelector('svg'));
    if (iconOnly) button.dataset.feedback = feedback;
    else button.textContent = feedback;
    timeout = setTimeout(() => {
      if (iconOnly) delete button.dataset.feedback;
      else button.textContent = 'Copy';
    }, 1600);
  };
}

// The daily samples illustrate the dashboard layout. The final point always
// follows the accessible value exposed by the real Blood slider in the iframe.
const historyData = [24,51,32,63,90,54,67,40,72,67,35,54,79,86,52,38,57,34,64,87,65,75,52,20,60,35,80,50,90,64];
let period = 7;
let days = [];
const graph = document.querySelector('.graph');
function dayLabel(index) {
  return index === days.length - 1 ? 'Today' : (days.length - 1 - index) + 'd ago';
}
function showPoint(index, tooltip = false) {
  const x = index * 100 / (days.length - 1);
  const y = 100 - days[index];
  const dot = byId('plotDot');
  dot.style.left = x + '%';
  dot.style.top = y + '%';
  const hint = byId('plotHint');
  hint.hidden = !tooltip;
  if (tooltip) {
    hint.style.left = 'clamp(42px, ' + x + '%, 100% - 42px)';
    hint.style.top = y + '%';
    hint.textContent = dayLabel(index) + ' · ' + days[index] + '%';
  }
}
function plot() {
  days = historyData.slice(-period);
  byId('current').textContent = days.at(-1) + '%';
  byId('mean').textContent = Math.round(days.reduce((total,n) => total + n) / period) + '%';
  byId('peak').textContent = Math.max(...days) + '%';
  byId('chart').setAttribute('aria-label', 'Last ' + period + ' days of focus progress in percent. ' + days.join(', '));
  const step = 700 / (days.length - 1);
  let path = 'M0 ' + (100 - days[0]) * 1.56;
  for (let i = 1; i < days.length; i++) {
    const x = step * i, y = (100 - days[i]) * 1.56;
    path += ' C' + (x - step * .6) + ' ' + (100 - days[i-1]) * 1.56 + ' ' + (x - step * .4) + ' ' + y + ' ' + x + ' ' + y;
  }
  byId('fill').setAttribute('d', path + ' L700 156 H0 Z');
  byId('line').setAttribute('d', path);
  byId('labels').replaceChildren(...Array.from({ length:4 }, (_, i) => {
    const label = document.createElement('span');
    label.textContent = dayLabel(Math.round(i * (days.length - 1) / 3));
    return label;
  }));
  showPoint(days.length - 1);
}
plot();
graph.onpointermove = e => {
  const x = Math.min(1, Math.max(0, (e.clientX - graph.getBoundingClientRect().left) / graph.clientWidth));
  showPoint(Math.round(x * (days.length - 1)), true);
};
graph.onpointerleave = () => showPoint(days.length - 1);
for (const group of document.querySelectorAll('.switcher')) {
  const buttons = group.querySelectorAll('button');
  for (const button of buttons) button.onclick = () => {
    for (const choice of buttons) {
      choice.setAttribute('aria-pressed', String(choice === button));
      const result = choice.getAttribute('aria-controls');
      if (result) byId(result).hidden = button !== choice;
    }
    if (button.dataset.days) {
      period = Number(button.dataset.days);
      plot();
    }
  };
}
const frame = document.querySelector('#playground iframe');
let watch;
function observeValue() {
  watch?.disconnect();
  const access = frame.contentDocument?.getElementById('access');
  if (!access) return;
  function readValue() {
    const slider = access.querySelector('[role="slider"]');
    if (!slider) return;
    const value = Number(slider.getAttribute('aria-valuenow'));
    if (value === historyData.at(-1) || !Number.isFinite(value)) return;
    historyData[historyData.length - 1] = value;
    plot();
  }
  watch = new MutationObserver(readValue);
  watch.observe(access, { subtree:true, childList:true, attributeFilter:['aria-valuenow'] });
  readValue();
}
frame.addEventListener('load', observeValue);
observeValue();
