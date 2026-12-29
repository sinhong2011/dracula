const byId = id => document.getElementById(id);
const repo = 'https://github.com/sinhong2011/dracula';
const download = repo + '/releases/download/v0.5.0/';
const windowsCommand = byId('installCode').textContent;
const platforms = {
  windows: ['PowerShell 7', 'install.ps1', windowsCommand, byId('native').textContent, byId('after').textContent],
  mac: ['Terminal', 'install.sh', 'curl -fL ' + download + 'install.sh -o install.sh\nsh ./install.sh\nexport PATH="$HOME/.local/bin:$PATH"',
    'Install Xcode Command Line Tools with xcode-select --install. Use a native arm64 shell on Apple silicon.',
    'The installer links the command in ~/.local/bin. Add that directory to your shell profile to keep it on PATH.']
};
function chooseOS(os) {
  const [shell, script, command, native, after] = platforms[os];
  byId('shell').textContent = shell;
  byId('native').textContent = native;
  byId('after').textContent = after;
  byId('installCode').textContent = command;
  byId('review').href = repo + '/blob/v0.5.0/' + script;
  for (const button of document.querySelectorAll('[data-os]')) {
    button.setAttribute('aria-pressed', String(os === button.dataset.os));
  }
}
for (const button of document.querySelectorAll('[data-os]')) {
  button.onclick = () => chooseOS(button.dataset.os);
}
if (/Macintosh/.test(navigator.userAgent)) chooseOS('mac');

const templates = {
  minimal: ['Counter', 'minimal', 'minimal', byId('detail').textContent],
  starter: ['MyTasks', 'starter', 'starter-en-dark', 'A session-only task list. Try composing Chinese text, switching themes and copying a task.'],
  sidebar: ['Journal', 'sidebar', 'sidebar', 'A trail journal with animated navigation and a separate progress value for each trail.'],
  dashboard: ['Focus', 'dashboard', 'dashboard', 'A focus log with a weekly chart and a live progress summary.'],
  'multi-window': ['ColorDesk', 'multi_window', 'multi-window', 'A color picker with a floating panel that shares state with the main window.'],
  tray: ['MyTimer', 'traydemo', '', 'A Windows utility with translated tray labels. If the tray is unavailable, closing the window quits the app.']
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
      preview.src = 'images/' + image + '.png';
      preview.alt = detail;
    } else {
      byId('trayCode').textContent = 'let tray = dracula.tray.open(\n    TITLE, show_label(lang), quit_label(lang)\n)\ndefer { if tray { dracula.tray.close() } }';
    }
  };
}

for (const button of document.querySelectorAll('[data-copy]')) {
  button.onclick = async () => {
    const block = byId(button.dataset.copy);
    try {
      await navigator.clipboard.writeText(block.textContent);
      button.textContent = 'Copied';
    } catch {
      const selection = window.getSelection();
      const range = document.createRange();
      range.selectNodeContents(block);
      selection.removeAllRanges();
      selection.addRange(range);
      button.textContent = 'Selected';
    }
    setTimeout(() => { button.textContent = 'Copy'; }, 1500);
  };
}
