import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

// Keep the existing Markdown focus regression test after removing the runner.
const actions = await readFile(new URL('../actions.lua', import.meta.url), 'utf8');
const source = actions.match(/if ft == "markdown" then\s+code.eval_async\(\[\[([\s\S]*?)\]\]\)/)[1];
const preview = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', source);
for (const scheme of ['file', 'vscode-remote']) {
  const document = { uri: { scheme, path: '/project/a.md' } };
  const editor = { document, viewColumn: 3, selection: { active: { line: 2 } } };
  const calls = [];
  const vscode = {
    commands: { executeCommand: async (...args) => {
      calls.push(args);
      vscode.window.activeTextEditor = undefined;
    } },
    window: {
      activeTextEditor: editor,
      showTextDocument: async (...args) => {
        calls.push(args);
        vscode.window.activeTextEditor = editor;
      },
    },
  };
  await preview(vscode);
  assert.deepEqual(calls, [
    ['markdown.showPreviewToSide', document.uri],
    [document, { viewColumn: 3, selection: editor.selection, preserveFocus: false }],
  ]);
  assert.equal(vscode.window.activeTextEditor, editor);
  vscode.window.activeTextEditor = undefined;
  await preview(vscode);
  assert.equal(calls.length, 2);
}
console.log('PASS: Markdown preview restores the original group and selection locally and remotely');
