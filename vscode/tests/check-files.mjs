import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../files.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
class TabInputText {
  constructor(path, scheme = 'file') {
    this.uri = { fsPath: path, scheme, toString: () => `${scheme}:${path}` };
  }
}
const tab = path => ({ label: path, input: new TabInputText(path) });
const opened = [];
let selectedIndex = 0;
let pickerItems;
const window = {
  tabGroups: {
    all: [
      { tabs: [{ label: 'Welcome', input: {} }, tab('a.md'), tab('b.md')] },
      { tabs: [tab('b.md')] },
    ],
    activeTabGroup: { viewColumn: 2 },
  },
  showTextDocument: async (uri, options) => opened.push([uri.fsPath, options]),
  showQuickPick: async items => {
    pickerItems = items;
    return items[selectedIndex];
  },
};
// Labels are workspace-relative paths, so directories are part of the match.
const workspace = { asRelativePath: uri => uri.fsPath.replace(/^\/ws\//, '') };
const vscode = { window, workspace, TabInputText };
window.tabGroups.all.push({ tabs: [tab('/ws/sub/dir/c.md'), tab('/elsewhere/d.md')] });
await execute(vscode, {});
assert.deepEqual(pickerItems.map(item => item.label), ['a.md', 'b.md', 'sub/dir/c.md', '/elsewhere/d.md']);
assert.ok(pickerItems.every(item => item.description === undefined));
assert.deepEqual(opened.pop(), ['a.md', { viewColumn: 2, preview: false }]);
selectedIndex = 1;
await execute(vscode, {});
assert.equal(opened.pop()[0], 'b.md');
// Cancelling the picker leaves the current editor alone.
selectedIndex = 9;
await execute(vscode, {});
assert.equal(opened.length, 0);
// Standalone Git snapshots are text tabs too. Exclude them by URI scheme,
// while keeping real source files even if their names contain "Index".
const index = { label: 'a.md (Index)', input: new TabInputText('a.md', 'git') };
const history = { label: 'a.md (HEAD)', input: new TabInputText('a.md?ref=HEAD', 'git') };
window.tabGroups.all = [{ tabs: [index, history, tab('a.md'), tab('Index.md'),
  tab('notes (Index).md'), { label: 'diff', input: { original: {}, modified: {} } }] }];
selectedIndex = 0;
await execute(vscode, {});
assert.deepEqual(pickerItems.map(item => item.label), ['a.md', 'Index.md', 'notes (Index).md']);
assert.equal(opened.pop()[0], 'a.md');
window.tabGroups.all = [{ tabs: [index, history] }];
await execute(vscode, {});
assert.deepEqual(pickerItems, []);
assert.equal(opened.length, 0);
// Identical remote paths on different hosts are different files. Keep the URI,
// not just fsPath, when opening in the current editor group.
const remote = authority => {
  const item = tab('/project/file.py');
  item.input.uri.scheme = 'vscode-remote';
  item.input.uri.toString = () => `vscode-remote://${authority}/project/file.py`;
  return item;
};
window.tabGroups.all = [{ tabs: [remote('ssh-remote+one'), remote('ssh-remote+two')] }];
let openedUri;
window.showTextDocument = async uri => { openedUri = uri.toString(); };
selectedIndex = 1;
await execute(vscode, {});
assert.equal(openedUri, 'vscode-remote://ssh-remote+two/project/file.py');
// bdelete removes all views of the current file, without touching a matching
// path on another host, and lets VS Code confirm unsaved changes itself.
const one = remote('ssh-remote+one');
const two = remote('ssh-remote+two');
const duplicate = remote('ssh-remote+one');
window.tabGroups.all = [{ tabs: [one, two] }, { tabs: [duplicate] }];
window.activeTextEditor = { document: { uri: one.input.uri } };
let closed;
window.tabGroups.close = async (tabs, preserveFocus) => { closed = { tabs, preserveFocus }; };
await execute(vscode, { close: true });
assert.deepEqual(closed.tabs, [one, duplicate]);
assert.equal(closed.preserveFocus, true);
const bindings = JSON.parse(await readFile(new URL('../keybindings.json', import.meta.url), 'utf8'));
const copyName = bindings.find(binding => binding.key === 'y n');
assert.equal(copyName.args.commands[0], 'copyFilePath');
const nameSource = copyName.args.commands[1].args.match(/\[\[([\s\S]*?)\]\]/)[1];
const copy = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', nameSource);
let clipboard;
vscode.env = { clipboard: { readText: async () => clipboard, writeText: async text => { clipboard = text; } } };
for (const path of ['/remote/path/file name.cpp', 'C:\\project\\file name.cpp', '/remote/path/folder/']) {
  clipboard = path;
  await copy(vscode);
  assert.equal(clipboard, path.endsWith('/') ? 'folder' : 'file name.cpp');
}
console.log('PASS: global/remote file picker, relative-path labels, Git snapshot filtering, real Index filenames, deduplication, current group, cancellation');
