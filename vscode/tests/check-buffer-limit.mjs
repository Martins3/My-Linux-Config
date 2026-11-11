import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../buffer-limit.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
class TabInputText {
  constructor(scheme = 'file') { this.uri = { scheme }; }
}
class TabInputNotebook extends TabInputText {}
const file = (label, options = {}) => ({ label, input: new TabInputText(), ...options });
const diff = label => ({ label, input: { original: { scheme: 'git' }, modified: { scheme: 'file' } } });
const group = { tabs: [], activeTab: undefined };
const second = { tabs: [], activeTab: undefined };
const tabListeners = new Set();
const groupListeners = new Set();
const listen = listeners => callback => {
  listeners.add(callback);
  return { dispose: () => listeners.delete(callback) };
};
const emit = opened => {
  for (const listener of tabListeners) listener({ opened });
};
const closed = [];
const errors = [];
let veto = false;
const groups = {
  all: [group, second], activeTabGroup: group,
  onDidChangeTabs: listen(tabListeners),
  onDidChangeTabGroups: listen(groupListeners),
  close: async (tab, preserveFocus) => {
    assert.equal(preserveFocus, true);
    if (veto) return false;
    closed.push(tab.label);
    for (const g of groups.all) g.tabs = g.tabs.filter(item => item !== tab);
    emit([]);
    return true;
  },
};
const vscode = {
  TabInputText, TabInputNotebook,
  window: { tabGroups: groups, showErrorMessage: message => errors.push(message) },
};
const settle = () => new Promise(resolve => setImmediate(resolve));
const open = tab => {
  group.tabs.push(tab);
  group.activeTab = tab;
  emit([tab]);
};
const setup = async tabs => {
  group.tabs = tabs;
  second.tabs = [];
  group.activeTab = tabs.at(-1);
  groups.activeTabGroup = group;
  closed.length = 0;
  await execute(vscode, { limit: 6 });
};

// Browsing many diffs preserves all six source buffers, across editor groups.
const six = Array.from({ length: 6 }, (_, i) => file(String(i + 1)));
await setup(six);
for (let i = 0; i < 12; i++) open(diff('diff' + i));
second.tabs.push(diff('multi-file diff'));
for (const listener of groupListeners) listener({ opened: [second] });
open(file('deleted/HEAD', { input: new TabInputText('git') }));
open(file('stage sentinel', { input: new TabInputText('untitled') }));
await settle();
assert.deepEqual(closed, []);
assert.ok(six.every(tab => group.tabs.includes(tab)));

// Revisiting the oldest file updates LRU; opening a seventh closes file 2.
group.activeTab = six[0];
emit([]);
open(file('7', { input: new TabInputText('vscode-remote') }));
await settle();
assert.deepEqual(closed, ['2']);
assert.equal(group.tabs.filter(tab => tab.input instanceof TabInputText &&
  ['file', 'vscode-remote'].includes(tab.input.uri.scheme)).length, 6);

// Dirty/sticky files remain; notebook files in another group count as files.
await setup(Array.from({ length: 6 }, (_, i) => file(String(i + 1), {
  isDirty: i === 0, isSticky: i === 1,
})));
const notebook = file('notebook', { input: new TabInputNotebook() });
second.tabs.push(notebook);
second.activeTab = notebook;
groups.activeTabGroup = second;
emit([notebook]);
await settle();
assert.deepEqual(closed, ['3']);

// A restored over-limit session is left alone until a new ordinary file opens.
await setup(Array.from({ length: 8 }, (_, i) => file(String(i + 1))));
open(diff('restored diff'));
await settle();
assert.deepEqual(closed, []);
open(file('9'));
open(file('10'));
await settle();
assert.deepEqual(closed, ['1', '2', '3', '4']);

// Close vetoes stop cleanup; restarting/disposal removes old listeners and work.
await setup(Array.from({ length: 6 }, (_, i) => file(String(i + 1))));
veto = true;
open(file('7'));
await settle();
assert.deepEqual(closed, []);
assert.equal(group.tabs.length, 7);
veto = false;
assert.equal(tabListeners.size, 1);
assert.equal(groupListeners.size, 1);
open(file('8'));
globalThis.dotfilesBufferLimit.dispose();
await settle();
assert.deepEqual(closed, []);
assert.equal(tabListeners.size, 0);
assert.equal(groupListeners.size, 0);
assert.deepEqual(errors, []);
console.log('PASS: six source buffers survive diff browsing; file-only LRU, remote/notebook, dirty/sticky, restore, veto, disposal');
