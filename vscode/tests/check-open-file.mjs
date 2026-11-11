import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { posix } from 'node:path';

const script = await readFile(new URL('../open-file.js', import.meta.url), 'utf8');
const open = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', script);
class Uri {
  constructor(path, scheme = 'file', authority = '') { Object.assign(this, { path, scheme, authority }); }
  with(changes) { return Object.assign(new Uri(this.path, this.scheme, this.authority), changes); }
  toString() { return `${this.scheme}://${this.authority}${this.path}`; }
  static joinPath(uri, ...parts) { return uri.with({ path: posix.join(uri.path, ...parts) }); }
}
class TabInputTextDiff {
  constructor(original, modified) { Object.assign(this, { original, modified }); }
}
async function scenario({ source = new Uri('/project/src/main.c'), path = 'header.h',
  files = [], directories = [], roots = [new Uri('/project')], current = roots[0], input,
  error, switchEditor = false } = {}) {
  const opened = [], commands = [], messages = [], checked = [];
  const editor = { document: { uri: source }, viewColumn: 3 };
  const vscode = {
    Uri, TabInputTextDiff, FileType: { File: 1 },
    commands: { executeCommand: async (...args) => commands.push(args) },
    window: {
      activeTextEditor: editor,
      tabGroups: { activeTabGroup: { activeTab: { input } } },
      showTextDocument: async (...args) => opened.push(args),
      showInformationMessage: message => messages.push(message),
      showWarningMessage: message => messages.push(message),
    },
    workspace: {
      getWorkspaceFolder: () => current && { uri: current },
      workspaceFolders: roots.map(uri => ({ uri })),
      fs: { stat: async uri => {
        checked.push(uri.toString());
        if (switchEditor) vscode.window.activeTextEditor = undefined;
        if (error) throw error;
        if (files.some(file => file.toString() === uri.toString())) return { type: 1 };
        if (directories.some(file => file.toString() === uri.toString())) return { type: 2 };
        throw Object.assign(new Error('missing'), { code: 'FileNotFound' });
      } },
    },
  };
  await open(vscode, { path });
  return { opened, commands, messages, checked };
}
function expectFile(result, uri) {
  assert.equal(result.opened.length, 1);
  assert.equal(result.opened[0][0].toString(), uri.toString());
  assert.deepEqual(result.opened[0][1], { viewColumn: 3, preview: false });
  assert.deepEqual(result.messages, []);
}
const local = new Uri('/project/src/header.h');
expectFile(await scenario({ files: [local, new Uri('/project/header.h')] }), local);
const parent = new Uri('/project/include/header.h');
expectFile(await scenario({ path: '../include/header.h', files: [parent] }), parent);
const root = new Uri('/project/header.h');
expectFile(await scenario({ files: [root], directories: [local] }), root);
expectFile(await scenario({ path: root.path, files: [root] }), root);
expectFile(await scenario({ source: new Uri('/c:/project/main.c'), path: 'C:\\include\\header.h',
  files: [new Uri('/C:/include/header.h')] }), new Uri('/C:/include/header.h'));
const other = new Uri('/other/header.h');
expectFile(await scenario({ roots: [new Uri('/project'), new Uri('/other')],
  current: new Uri('/other'), files: [root, other] }), other);
for (const path of ['../include/header.h', '/project/include/header.h']) {
  const remote = new Uri('/project/include/header.h', 'vscode-remote', 'ssh-remote+host-a');
  const result = await scenario({ source: new Uri('/project/src/main.c', remote.scheme, remote.authority),
    path, files: [remote], roots: [new Uri('/project', remote.scheme, remote.authority)] });
  expectFile(result, remote);
  assert.ok(result.checked.every(uri => uri.startsWith('vscode-remote://ssh-remote+host-a/')));
}
const missing = await scenario();
assert.equal(missing.opened.length, 0);
assert.match(missing.messages[0], /找不到/);
assert.equal(new Set(missing.checked).size, missing.checked.length);
const denied = await scenario({ error: Object.assign(new Error('denied'), { code: 'NoPermissions' }) });
assert.equal(denied.opened.length, 0);
assert.match(denied.messages[0], /denied/);
assert.equal((await scenario({ files: [local], switchEditor: true })).opened.length, 0);
for (const scheme of ['file', 'git', 'vscode-remote']) {
  const result = await scenario({ path: '',
    input: new TabInputTextDiff(new Uri('/project/main.c', 'git'), new Uri('/project/main.c', scheme)) });
  assert.deepEqual(result.commands, [['git.openFile']]);
  assert.deepEqual(result.checked, []);
}
console.log('PASS: gf relative/absolute paths, workspace ordering, remote authority, missing/directory/permission handling, focus protection, Git diff routing');
