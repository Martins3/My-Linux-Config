import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../diff-navigation.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
class TabInputTextDiff {
  constructor(original, modified) { Object.assign(this, { original, modified }); }
}
class TabInputNotebookDiff extends TabInputTextDiff {}
const uri = (scheme, path, ref) => ({ scheme, path, query: ref, authority: 'ssh-remote+test' });
const diff = (label, original, modified) => ({ label, input: new TabInputTextDiff(original, modified) });
const working = diff('working', uri('git', '/a', '~'), uri('vscode-remote', '/a'));
const staged = diff('staged', uri('git', '/b', 'HEAD'), uri('git', '/b', ''));
const ordinary = { label: 'source', input: { uri: uri('file', '/c') } };
const compare = diff('compare', uri('file', '/x'), uri('file', '/y'));
const notebook = { label: 'notebook', input: new TabInputNotebookDiff(uri('git', '/n', '~'), uri('file', '/n')) };
const first = { viewColumn: 1, tabs: [working, ordinary, compare], activeTab: working };
const second = { viewColumn: 2, tabs: [staged, notebook], activeTab: staged };
const groups = { all: [first, second], activeTabGroup: first };
const calls = [];
const vscode = {
  TabInputTextDiff, TabInputNotebookDiff,
  window: { tabGroups: groups },
  commands: { executeCommand: async (command, original, modified, label, options) => {
    assert.equal(command, 'vscode.diff');
    assert.equal(options.preview, false);
    const group = groups.all.find(group => group.viewColumn === options.viewColumn);
    const tab = group.tabs.find(tab => tab.label === label);
    assert.equal(original, tab.input.original);
    assert.equal(modified, tab.input.modified);
    calls.push(label);
    await new Promise(resolve => setImmediate(resolve));
    groups.activeTabGroup = group;
    group.activeTab = tab;
  } },
};
await execute(vscode, { direction: 1 });
assert.deepEqual(calls, ['staged']);
assert.equal(groups.activeTabGroup, second);
await execute(vscode, { direction: -1 });
assert.equal(calls.at(-1), 'working');
// Rapid requests serialize after each destination has actually opened.
await Promise.all([execute(vscode, { direction: 1 }), execute(vscode, { direction: 1 })]);
assert.deepEqual(calls.slice(-2), ['staged', 'notebook']);
await execute(vscode, { direction: 1 });
assert.equal(calls.at(-1), 'working');
await execute(vscode, { direction: -1 });
assert.equal(calls.at(-1), 'notebook');
const count = calls.length;
groups.activeTabGroup = first;
first.activeTab = ordinary;
await execute(vscode, { direction: 1 });
first.activeTab = compare;
await execute(vscode, { direction: -1 });
assert.equal(calls.length, count);
groups.all = [first];
first.tabs = [working];
first.activeTab = working;
await execute(vscode, { direction: 1 });
assert.equal(calls.length, count);
console.log('PASS: Git diff navigation across groups, wrap, exact staged/remote revisions, notebook, filtering, rapid keys');
