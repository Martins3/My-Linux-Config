import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../file-tree.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
class TabInputTextDiff {
  constructor(original, modified) { Object.assign(this, { original, modified }); }
}
class TabInputNotebookDiff extends TabInputTextDiff {}
const uri = (scheme, path) => ({ scheme, path });
const group = { activeTab: undefined };
let calls;
let settings;
const vscode = {
  TabInputTextDiff, TabInputNotebookDiff,
  ConfigurationTarget: { Global: 1 },
  window: { tabGroups: { activeTabGroup: group } },
  workspace: { getConfiguration: section => {
    assert.equal(section, 'scm');
    return {
      get: key => settings[key],
      inspect: key => ({ globalValue: settings[key] }),
      update: async (key, value, target) => {
        assert.equal(target, 1);
        calls.push(['update', key, value]);
        settings[key] = value;
      },
    };
  } },
  commands: { executeCommand: async command => {
    calls.push([command, settings.autoReveal]);
    if (command === 'workbench.scm.focus' && settings.fail) throw new Error('focus failed');
  } },
};
const run = async (input, reveal, initial = { autoReveal: false }) => {
  group.activeTab = input && { input };
  calls = [];
  settings = { ...initial };
  await execute(vscode, { reveal });
  return calls;
};

const file = { uri: uri('file', '/a') };
assert.deepEqual(await run(file, false), [['workbench.view.explorer', false]]);
assert.deepEqual(await run(file, true), [['revealInExplorer', false]]);
assert.deepEqual(await run(undefined, true), [['revealInExplorer', false]]);

const working = new TabInputTextDiff(uri('git', '/a'), uri('file', '/a'));
assert.deepEqual(await run(working, false), [['workbench.scm.focus', false]]);
// Reveal is enabled only while the view re-opens, then restored.
const reveal = [
  ['update', 'autoReveal', true],
  ['workbench.action.closeSidebar', true],
  ['workbench.scm.focus', true],
  ['update', 'autoReveal', false],
];
assert.deepEqual(await run(working, true), reveal);
const remote = new TabInputTextDiff(uri('git', '/a'), uri('vscode-remote', '/a'));
assert.deepEqual(await run(remote, true), reveal);
const notebook = new TabInputNotebookDiff(uri('git', '/n'), uri('file', '/n'));
assert.deepEqual(await run(notebook, true), reveal);
// A failed focus still restores the setting.
await assert.rejects(run(working, true, { autoReveal: false, fail: true }), /focus failed/);
assert.deepEqual(calls.at(-1), ['update', 'autoReveal', false]);

const staged = new TabInputTextDiff(uri('git', '/b'), uri('git', '/b'));
assert.deepEqual(await run(staged, true), [['workbench.scm.focus', false]]);
// With autoReveal already on, the native view reveals by itself.
assert.deepEqual(await run(working, true, { autoReveal: true }), [['workbench.scm.focus', true]]);
console.log('PASS: Space ft/fo Explorer for files, Source Control for diffs, temporary autoReveal restore, staged/remote/notebook');
