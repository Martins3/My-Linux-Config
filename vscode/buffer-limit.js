// Keep the file-buffer limit independent of SCM diff/preview editors.
globalThis.dotfilesBufferLimit?.dispose();
const groups = vscode.window.tabGroups;
const recent = new Map();
let clock = 0;
let lastActive;
let disposed = false;
let pending = Promise.resolve();
const isFile = tab => {
  const input = tab.input;
  return (input instanceof vscode.TabInputText ||
    (vscode.TabInputNotebook && input instanceof vscode.TabInputNotebook)) &&
    ['file', 'vscode-remote'].includes(input.uri.scheme);
};
const files = () => groups.all.flatMap(group => group.tabs).filter(isFile);
const remember = () => {
  const open = new Set(files());
  for (const tab of recent.keys()) if (!open.has(tab)) recent.delete(tab);
  for (const tab of open) if (!recent.has(tab)) recent.set(tab, ++clock);
  const active = groups.activeTabGroup.activeTab;
  if (active !== lastActive && open.has(active)) recent.set(active, ++clock);
  lastActive = active;
};
const enforce = async () => {
  while (!disposed) {
    const open = files();
    if (open.length <= args.limit) return;
    const active = groups.activeTabGroup.activeTab;
    const candidates = open.filter(tab => !tab.isDirty && !tab.isSticky && tab !== active);
    candidates.sort((a, b) => recent.get(a) - recent.get(b));
    const oldest = candidates[0];
    if (!oldest || !await groups.close(oldest, true)) return;
    // A veto or delayed tab notification must not cause an infinite close loop.
    if (files().includes(oldest)) return;
  }
};
const schedule = () => {
  pending = pending.then(enforce).catch(error => {
    if (!disposed) vscode.window.showErrorMessage('文件标签数量限制失败：' + error.message);
  });
};
const listeners = [
  groups.onDidChangeTabs(event => {
    remember();
    // Diff-only navigation must never evict a source file, even if restoring
    // a session left more than six ordinary files open.
    if (event.opened.some(isFile)) schedule();
  }),
  groups.onDidChangeTabGroups(event => {
    remember();
    if (event.opened.some(group => group.tabs.some(isFile))) schedule();
  }),
];
remember();
globalThis.dotfilesBufferLimit = {
  dispose() {
    disposed = true;
    for (const listener of listeners) listener.dispose();
  },
};
