import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../header-source.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
let available = ['clangd.switchheadersource', 'C_Cpp.SwitchHeaderSource'];
const calls = [];
const messages = [];
const vscode = {
  commands: { getCommands: async () => available, executeCommand: async name => calls.push(name) },
  window: { showInformationMessage: message => messages.push(message) },
};
await execute(vscode, {});
assert.deepEqual(calls.splice(0), ['clangd.switchheadersource']);
await execute(vscode, { split: 'workbench.action.splitEditorRight' });
assert.deepEqual(calls.splice(0), ['workbench.action.splitEditorRight', 'clangd.switchheadersource']);
available = ['C_Cpp.SwitchHeaderSource'];
await execute(vscode, { split: 'workbench.action.splitEditorDown' });
assert.deepEqual(calls.splice(0), ['workbench.action.splitEditorDown', 'C_Cpp.SwitchHeaderSource']);
available = [];
await execute(vscode, { split: 'workbench.action.splitEditorRight' });
assert.equal(calls.length, 0);
assert.equal(messages.length, 1);
console.log('PASS: source/header provider selection, split direction, missing service preserves layout');
