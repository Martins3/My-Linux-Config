import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../resize-view.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
const listeners = new Map();
let enabled = false;
let statuses = 0;
const subscribe = event => callback => {
  listeners.set(event, callback);
  return { dispose: () => listeners.delete(event) };
};
const vscode = {
  commands: { executeCommand: async (command, context, value) => {
    assert.equal(command, 'setContext');
    assert.equal(context, 'dotfiles.resizeView');
    enabled = value;
  } },
  window: {
    setStatusBarMessage: () => { statuses++; return { dispose: () => statuses-- }; },
    onDidChangeActiveTextEditor: subscribe('editor'),
    onDidChangeTextEditorSelection: subscribe('selection'),
    onDidChangeWindowState: subscribe('window'),
  },
};
const stopped = () => {
  assert.equal(enabled, false);
  assert.equal(statuses, 0);
  assert.equal(listeners.size, 0);
};
for (const event of ['editor', 'selection', 'window', 'exit']) {
  await execute(vscode, {});
  await execute(vscode, {}); // Re-entering must release the previous listeners.
  assert.equal(enabled, true);
  assert.equal(statuses, 1);
  assert.equal(listeners.size, 3);
  if (event === 'exit') await execute(vscode, { stop: true });
  else listeners.get(event)({ focused: false });
  stopped();
}
await execute(vscode, { stop: true });
stopped();

const bindings = JSON.parse(await readFile(new URL('../keybindings.json', import.meta.url), 'utf8'));
const matches = (when, context) => Function(`return (${when.replace(/[\w.]+/g,
  token => JSON.stringify(context[token] ?? false))})`)();
const entry = bindings.find(b => b.key === 'c a');
const resize = bindings.filter(b => b.when?.startsWith('dotfiles.resizeView'));
const base = { 'neovim.init': true, 'dotfiles.resizeView': true };
for (const region of ['filesExplorerFocus', 'sideBarFocus', 'auxiliaryBarFocus', 'panelFocus', 'editorAreaFocus']) {
  const context = { ...base, [region]: true };
  assert.ok(matches(entry.when, context));
  for (const key of 'hjkl') {
    // Last matching binding must beat the tree's normal navigation bindings.
    const binding = bindings.filter(b => b.key === key && matches(b.when, context)).at(-1);
    assert.equal(binding.command, `workbench.action.${'hj'.includes(key) ? 'increase' : 'decrease'}ViewSize`);
  }
}
for (const guard of ['editorTextFocus', 'inputFocus', 'terminalFocus', 'inQuickOpen']) {
  const context = { ...base, [guard]: true };
  assert.ok(!matches(entry.when, context));
  assert.ok(!resize.some(b => 'hjklq'.includes(b.key) && matches(b.when, context)));
}
assert.ok(!matches(entry.when, { ...base, 'neovim.init': false }));
assert.equal(bindings.find(b => b.command === 'git.commit').key, 'ctrl+c');
console.log('PASS: native resize mode, repeat entry, cleanup, view bindings, navigation priority and input guards');
