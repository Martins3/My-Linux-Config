import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../find-files.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', source);
const uris = ['cutlass/docs/simple.md', 'other/cutlass.md'].map(path => ({
  path, toString: () => `vscode-remote://ssh-remote+test/project/${path}`,
}));
let accept, hide, picker, pendingSearch, opened, token, information, error;
let scans = 0;
let excludes = {};
let ignoreFiles = true;
let watcherCount = 0;
const ignoreEvents = {};
const folder = (host = 'test') => ({ name: 'project', uri: {
  toString: () => `vscode-remote://ssh-remote+${host}/project`,
} });
delete globalThis.dotfilesFindFilesCache;
delete globalThis.dotfilesFindFilesIgnoreWatcher;
delete globalThis.dotfilesFindFilesIgnoreVersion;
const vscode = {
  CancellationTokenSource: class {
    token = { isCancellationRequested: false };
    constructor() { token = this.token; }
    cancel() { this.token.isCancellationRequested = true; }
    dispose() {}
  },
  commands: { executeCommand: async () => { throw new Error('Do not fall back to editor history'); } },
  workspace: {
    workspaceFolders: [folder()],
    getConfiguration: section => ({ get: key => section === 'files' ? excludes : key === 'useIgnoreFiles' ? ignoreFiles : undefined }),
    createFileSystemWatcher: pattern => {
      assert.equal(pattern, '**/{.ignore,.gitignore,.rgignore}');
      watcherCount++;
      return {
        onDidChange: callback => { ignoreEvents.change = callback; },
        onDidCreate: callback => { ignoreEvents.create = callback; },
        onDidDelete: callback => { ignoreEvents.delete = callback; },
      };
    },
    asRelativePath: (uri, multiRoot) => `${multiRoot ? 'project/' : ''}${uri.path}`,
    findFiles: (include, exclude, max, passedToken) => {
      scans++;
      assert.equal(include, ''); // A positive glob would override ignore rules.
      assert.equal(exclude, undefined);
      assert.equal(max, undefined);
      assert.equal(passedToken, token);
      return pendingSearch;
    },
  },
  window: {
    tabGroups: { activeTabGroup: { viewColumn: 2 } },
    createQuickPick: () => (picker = {
      onDidAccept: callback => { accept = callback; },
      onDidHide: callback => { hide = callback; },
      show() {}, hide: () => hide(), dispose() { this.disposed = true; },
    }),
    showTextDocument: async (uri, options) => { opened = { uri, options }; },
    showErrorMessage: message => { error = message; },
    showInformationMessage: message => { information = message; },
  },
};
const flush = () => new Promise(resolve => setImmediate(resolve));
pendingSearch = Promise.resolve(uris);
let run = execute(vscode);
await flush();
assert.deepEqual(picker.items.map(item => item.label), uris.map(uri => uri.path));
assert.equal(picker.busy, false);
picker.selectedItems = [picker.items[0]];
accept();
await run;
assert.equal(opened.uri, uris[0]);
assert.deepEqual(opened.options, { viewColumn: 2, preview: false });
assert.equal(picker.disposed, true);
// A warm open shows cached items before scanning and does not scan again.
const initialScans = scans;
run = execute(vscode);
assert.equal(picker.items[0].uri, uris[0]);
assert.equal(picker.busy, false);
hide();
await run;
await flush();
assert.equal(scans, initialScans);
assert.equal(picker.matchOnDescription, false);
assert.equal(globalThis.dotfilesFindFilesCache.items[0].label, 'cutlass/docs/simple.md');
assert.equal(watcherCount, 1);
// An expired cache remains immediately usable while a slow refresh is pending.
globalThis.dotfilesFindFilesCache.updatedAt = 0;
let resolveRefresh;
pendingSearch = new Promise(resolve => { resolveRefresh = resolve; });
run = execute(vscode);
assert.equal(picker.items[0].uri, uris[0]);
assert.equal(picker.busy, true);
await flush();
picker.selectedItems = [picker.items[0]];
accept();
await run; // Must finish without waiting for resolveRefresh.
assert.equal(token.isCancellationRequested, true);
resolveRefresh([]);
await flush();
assert.equal(globalThis.dotfilesFindFilesCache.items.length, 2);
// A completed background refresh replaces the old list, including new files.
const added = { path: 'cutlass/new.md' };
pendingSearch = Promise.resolve([...uris, added]);
run = execute(vscode);
assert.equal(picker.items.length, 2);
await flush();
assert.equal(picker.items.length, 3);
hide();
await run;
// A failed refresh keeps the cached list usable.
globalThis.dotfilesFindFilesCache.updatedAt = 0;
pendingSearch = Promise.reject(new Error('refresh offline'));
run = execute(vscode);
await flush();
assert.match(error, /refresh offline/);
assert.equal(picker.items.length, 3);
assert.equal(picker.busy, false);
assert.notEqual(picker.disposed, true);
hide();
await run;
// Escape during a remote scan cancels it; late results do not update the picker.
delete globalThis.dotfilesFindFilesCache;
opened = undefined;
let resolveSearch;
pendingSearch = new Promise(resolve => { resolveSearch = resolve; });
run = execute(vscode);
hide();
await flush();
assert.equal(token.isCancellationRequested, true);
resolveSearch(uris);
await run;
assert.equal(picker.items, undefined);
assert.equal(opened, undefined);
// Multi-root labels retain the workspace name, and scan errors close the picker.
vscode.workspace.workspaceFolders = [folder(), folder('two')];
pendingSearch = Promise.resolve(uris);
run = execute(vscode);
await flush();
assert.equal(picker.items[0].label, 'project/cutlass/docs/simple.md');
hide();
await run;
// Remote authority and exclusion changes invalidate a fresh cache.
vscode.workspace.workspaceFolders = [folder('other')];
run = execute(vscode);
assert.equal(picker.items, undefined);
await flush();
hide();
await run;
excludes = { '**/build/**': true };
run = execute(vscode);
assert.equal(picker.items, undefined);
await flush();
hide();
await run;
// Settings and ignore-file changes invalidate even a fresh shared cache.
ignoreFiles = false;
run = execute(vscode);
assert.equal(picker.items, undefined);
await flush();
hide();
await run;
for (const event of ['change', 'create', 'delete']) {
  ignoreEvents[event]();
  run = execute(vscode);
  assert.equal(picker.items, undefined);
  await flush();
  hide();
  await run;
}
// An old scan cannot make its pre-ignore-change cache valid again.
ignoreEvents.change();
pendingSearch = new Promise(resolve => { resolveSearch = resolve; });
run = execute(vscode);
await flush();
ignoreEvents.change();
resolveSearch(uris);
await flush();
hide();
await run;
pendingSearch = Promise.resolve(uris);
run = execute(vscode);
assert.equal(picker.items, undefined);
await flush();
hide();
await run;
delete globalThis.dotfilesFindFilesCache;
pendingSearch = Promise.reject(new Error('offline'));
await execute(vscode);
assert.match(error, /offline/);
vscode.workspace.workspaceFolders = [];
await execute(vscode);
assert.match(information, /项目文件夹/);
delete globalThis.dotfilesFindFilesCache;
delete globalThis.dotfilesFindFilesIgnoreWatcher;
delete globalThis.dotfilesFindFilesIgnoreVersion;
console.log('PASS: path labels, cache, ignore changes/settings, stale scans, remote URI, cancellation, errors');
