import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../function-start.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', source);
class Position {
  constructor(line, character = 0) { Object.assign(this, { line, character }); }
  compareTo(p) { return this.line - p.line || this.character - p.character; }
  isBefore(p) { return this.compareTo(p) < 0; }
  isEqual(p) { return this.compareTo(p) === 0; }
}
class Range {
  constructor(start, end) { Object.assign(this, { start, end }); }
  contains(p) { return this.start.compareTo(p) <= 0 && this.end.compareTo(p) >= 0; }
}
const range = (first, last) => new Range(new Position(first), new Position(last, 80));
const uri = { toString: () => 'vscode-remote://ssh-remote+host/project/file.py' };
const document = { uri, version: 1, lineAt: line => ({ firstNonWhitespaceCharacterIndex: line === 12 ? 8 : 4 }) };
const editor = { document, selection: { active: new Position(16) }, revealRange: range => calls.push(range) };
const kinds = { Function: 11, Method: 5, Constructor: 8, Class: 4 };
const symbol = (kind, start, end, children = []) => ({ kind, range: range(start, end), selectionRange: range(start, start), children });
let symbols, mutate;
const calls = [], messages = [];
class Selection { constructor(anchor, active) { Object.assign(this, { anchor, active }); } }
const vscode = { Position, Range, Selection, TextEditorRevealType: { InCenterIfOutsideViewport: 2 }, SymbolKind: kinds, window: { activeTextEditor: editor, showInformationMessage: text => messages.push(text) },
  commands: { executeCommand: async (command, ...args) => {
    if (command === 'vscode.executeDocumentSymbolProvider') { mutate?.(); return symbols; }
    calls.push({ command, args });
  } } };
async function jump(line, expected, character = 0) {
  editor.selection.active = new Position(line, character);
  calls.length = 0;
  await execute(vscode);
  if (expected === undefined) { assert.equal(calls.length, 0); return; }
  assert.equal(editor.selection.active.line, expected);
  assert.equal(calls[0].start.line, expected);
}
symbols = [symbol(kinds.Class, 0, 40, [symbol(kinds.Method, 10, 20, [symbol(kinds.Function, 12, 14)])])];
await jump(16, 10); // Past a nested function, still inside the outer method.
await jump(13, 12); // Inside the nested function.
await jump(12, 10, 8); // At the nested header, move to the enclosing method.
await jump(30, 12); // Outside functions, use the preceding function start.
await jump(1, undefined); // Never jump to the class header.
symbols = [{ ...symbol(kinds.Function, 6, 9), range: range(4, 9) }];
await jump(8, 6); // Skip decorators and leading comments.
symbols = [symbol(kinds.Constructor, 5, 9)];
await jump(8, 5);
symbols = [{ kind: kinds.Function, location: { uri, range: range(3, 7) } }];
await jump(5, 3); // Flat SymbolInformation providers.
symbols = [];
await jump(10, undefined);
assert.ok(messages.length);
symbols = [symbol(kinds.Function, 1, 20)];
mutate = () => { editor.selection.active = new Position(30); };
await jump(10, undefined); // Delayed results cannot steal the cursor.
console.log('PASS: enclosing/nested functions, previous start, decorators, constructors, flat remote symbols, missing provider, stale cursor');
