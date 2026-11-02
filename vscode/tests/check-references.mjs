import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../references.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', source);
const uri = { toString: () => 'vscode-remote://ssh-remote+server/project/a.cc' };
const otherUri = { toString: () => 'vscode-remote://ssh-remote+server/project/b.cc' };
function range(line, start = 0, end = 4) {
  return {
    start: { line, character: start }, end: { line, character: end },
    isEqual(other) {
      return line === other.start.line && start === other.start.character && end === other.end.character;
    },
    contains(pos) { return line === pos.line && start <= pos.character && pos.character <= end; },
  };
}
const definition = { uri, range: range(1) };
const declaration = { targetUri: uri, targetSelectionRange: range(2, 1, 3), targetRange: range(2, 0, 20) };
const usage = { uri, range: range(10) };
const otherUsage = { uri: otherUri, range: range(1) };
let references = [];
let definitions = [definition];
let declarations = [declaration];
const calls = [];
const editor = { document: { uri }, selection: { active: { line: 0, character: 0 } } };
const vscode = {
  window: { activeTextEditor: editor },
  commands: { executeCommand: async (name, ...args) => {
    if (name === 'vscode.executeReferenceProvider') return references;
    if (name === 'vscode.executeDefinitionProvider') return definitions;
    if (name === 'vscode.executeDeclarationProvider') return declarations;
    calls.push([name, ...args]);
  } },
};
for (const usages of [[], [usage], [usage, otherUsage]]) {
  references = [definition, { uri, range: range(2) }, ...usages];
  await execute(vscode);
  const [command, origin, position, locations, multiple, message] = calls.pop();
  assert.equal(command, 'editor.action.goToLocations');
  assert.equal(origin, uri);
  assert.equal(position, editor.selection.active);
  assert.deepEqual(locations, usages);
  // Native Go To jumps for one location; Peek is used only for multiple locations.
  // Omitting openInPeek also makes accepting a result close the native Peek widget.
  assert.equal(multiple, 'peek');
  assert.equal(message, '没有找到引用');
}
references = definitions = declarations = undefined;
await execute(vscode);
assert.deepEqual(calls.pop()[3], []);
vscode.window.activeTextEditor = undefined;
await execute(vscode);
assert.equal(calls.length, 0);
console.log('PASS: reference-only navigation for zero/one/multiple results, remote URIs, LocationLinks, absent providers/editor');
