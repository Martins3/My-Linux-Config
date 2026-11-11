import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../scm-stage.js', import.meta.url), 'utf8');
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
const execute = new AsyncFunction('vscode', 'setTimeout', 'clearTimeout', source);
class TabInputTextDiff {
  constructor(modified) { this.modified = modified; }
}
class TabInputNotebookDiff extends TabInputTextDiff {}
const uri = (scheme, path, ref) => ({
  scheme, fsPath: path,
  query: ref === undefined ? '' : JSON.stringify({ path, ref }),
});
const file = uri('file', '/repo/file');
const index = uri('git', '/repo/file', '');

async function scenario(input, { state, noOpen = false, fail = false, oldInput = input } = {}) {
  const old = { input: oldInput };
  const target = { input };
  const scratch = { input: { uri: uri('untitled', 'stage-sentinel') } };
  const group = { activeTab: old, tabs: [old] };
  const listeners = new Set();
  const calls = [];
  const closed = [];
  let timeout;
  let disposed = false;
  let pending;
  const vscode = {
    TabInputTextDiff, TabInputNotebookDiff,
    Uri: { file: path => uri('file', path) },
    workspace: { openTextDocument: async options => {
      assert.equal(options.content, '');
      return {};
    } },
    window: {
      showTextDocument: async (_, options) => {
        assert.deepEqual(options, { preview: true, preserveFocus: true });
        group.tabs.push(scratch);
        group.activeTab = scratch;
      },
      tabGroups: {
        all: [group], activeTabGroup: group,
        onDidChangeTabs: listener => {
          listeners.add(listener);
          return { dispose: () => { listeners.delete(listener); disposed = true; } };
        },
        close: async (tab, preserveFocus) => {
          assert.equal(preserveFocus, true);
          closed.push(tab);
          group.tabs = group.tabs.filter(item => item !== tab);
        },
      },
    },
    extensions: { getExtension: () => ({ activate: async () => ({ getAPI: () => ({
      getRepository: () => ({ state }),
    }) }) }) },
    commands: { executeCommand: async (command, resource) => {
      calls.push([command, resource]);
      if (command === 'list.selectAndPreserveFocus') {
        // Like VS Code, return before the asynchronous selected-file open ends.
        pending = () => {
          group.activeTab = target;
          group.tabs.push(target);
          for (const listener of listeners) listener();
        };
      }
      if (fail && command.startsWith('git.')) throw new Error('Git failed');
    } },
  };
  const run = execute(vscode, callback => { timeout = callback; return 1; }, () => {});
  // Allow initialization/SCM selection to complete without opening the target.
  for (let i = 0; i < 8; i++) await Promise.resolve();
  assert.ok(pending);
  assert.ok(!calls.some(([command]) => command.startsWith('git.')), 'never act on the previous editor');
  if (noOpen) timeout();
  else pending();
  if (fail) await assert.rejects(run, /Git failed/);
  else await run;
  assert.ok(disposed);
  assert.deepEqual(closed, [scratch]);
  assert.equal(calls.at(-1)[0], 'workbench.scm.focus');
  assert.ok(!calls.some(([command]) => command === 'workbench.scm.action.focusNextResourceGroup'),
    'stage/unstage must not reset the selection to a resource-group header');
  assert.equal(globalThis.dotfilesScmStageRunning, false);
  return calls.filter(([command]) => command.startsWith('git.'));
}

// The URI from the selected diff decides the operation even when the same
// file has both staged and unstaged changes or an unrelated editor was active.
assert.deepEqual(await scenario(new TabInputTextDiff(file), {
  oldInput: new TabInputTextDiff(uri('file', '/repo/other')),
}), [['git.stageFile', file]]);
assert.deepEqual(await scenario(new TabInputTextDiff(index)), [['git.unstageFile', index]]);
const remote = uri('vscode-remote', '/remote/file');
assert.deepEqual(await scenario(new TabInputTextDiff(remote)), [['git.stageFile', remote]]);
assert.deepEqual(await scenario({ uri: file }), [['git.stageFile', file]]);
assert.deepEqual(await scenario(new TabInputNotebookDiff(index)), [['git.unstageFile', index]]);
const deleted = uri('git', '/repo/deleted', 'HEAD');
const change = { uri: uri('file', '/repo/deleted') };
assert.deepEqual(await scenario({ uri: deleted }, {
  state: { workingTreeChanges: [change], indexChanges: [] },
}), [['git.stageFile', deleted]]);
assert.deepEqual(await scenario({ uri: deleted }, {
  state: { workingTreeChanges: [], indexChanges: [change] },
}), [['git.unstageFile', deleted]]);
// A group that opens no editor, or an unsupported editor, cannot stage a file.
assert.deepEqual(await scenario(new TabInputTextDiff(file), { noOpen: true }), []);
assert.deepEqual(await scenario({}), []);
await scenario(new TabInputTextDiff(file), { fail: true });

const bindings = JSON.parse(await readFile(new URL('../keybindings.json', import.meta.url), 'utf8'));
const binding = bindings.find(item => item.key === 's' && item.when.includes('focusedView == workbench.scm'));
assert.equal(binding.command, 'vscode-neovim.lua');
for (const condition of ['listFocus', '!inputFocus', '!treeElementCanExpand', '!treeElementCanCollapse']) {
  assert.ok(binding.when.includes(condition));
}
for (const key of ['s', 'u', 'q']) {
  const diffBinding = bindings.find(item => item.key === key && item.when.includes('isInDiffRightEditor'));
  assert.ok(!diffBinding.args.commands.includes('workbench.scm.action.focusNextResourceGroup'));
}
const settings = JSON.parse(await readFile(new URL('../settings.json', import.meta.url), 'utf8'));
assert.equal(settings['scm.autoReveal'], false, 'editor changes must not reset SCM selection');
console.log('PASS: selected-file stage/unstage, delayed open, partial staging, remote/new/deleted/notebook files, cleanup');
