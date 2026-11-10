import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../remote-terminal.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
class Uri {
  constructor(path, authority = 'ssh-remote+test') { this.path = path; this.authority = authority; this.scheme = 'vscode-remote'; }
  with({ path }) { return new Uri(path, this.authority); }
  toString() { return `${this.scheme}://${this.authority}${this.path}`; }
  static joinPath(uri, name) { return uri.with({ path: uri.path.replace(/\/$/, '') + '/' + name }); }
}
const files = new Map();
const inspected = [];
const terminals = [];
const doc = {
  uri: new Uri("/work/project/tests/test odd's.py"), languageId: 'python', isDirty: false,
  save: async () => true,
  getText: () => 'class TestRemote:\n    def test_path(self):\n        pass\n',
};
const editor = { document: doc, selection: { active: { line: 2 } } };
const workspace = new Uri('/work/project');
const warnings = [];
const commands = [];
const vscode = {
  Uri,
  commands: { executeCommand: async (...args) => commands.push(args) },
  workspace: {
    getWorkspaceFolder: () => ({ uri: workspace }),
    fs: {
      stat: async uri => {
        inspected.push(uri.toString());
        if (!files.has(uri.path)) throw Object.assign(new Error('Missing'), { code: 'FileNotFound' });
        return {};
      },
      readFile: async uri => new TextEncoder().encode(files.get(uri.path)),
    },
  },
  window: {
    activeTextEditor: editor,
    showWarningMessage: message => warnings.push(message),
    showInformationMessage: message => warnings.push(message),
    createTerminal: options => {
      const terminal = { options, commands: [], sendText: command => terminal.commands.push(command), show() {} };
      terminals.push(terminal);
      return terminal;
    },
  },
};
const run = async (key, name = key) => execute(vscode, { key, name, save: ['lr', 'lt', 'lT', 'lp', 'leader_x'].includes(key) });
const latest = () => terminals.at(-1);
files.set('/work/project/.git', '');
files.set('/work/project/.venv/bin/python', '');
await run('lt');
assert.equal(latest().options.cwd.toString(), workspace.toString());
assert.equal(latest().commands[0], "cd '/work/project' && '/work/project/.venv/bin/python' -m pytest '/work/project/tests/test odd'\\''s.py'");
await run('lT');
assert.ok(latest().commands[0].endsWith("test odd'\\''s.py::TestRemote::test_path'"));
assert.ok(inspected.every(uri => uri.startsWith('vscode-remote://ssh-remote+test/')));
// Nested projects must not inherit the outer virtualenv.
files.set('/work/project/tests/ty.toml', '');
await run('lt');
assert.equal(latest().options.cwd.path, '/work/project/tests');
assert.ok(latest().commands[0].includes('python3 -m pytest'));
files.delete('/work/project/tests/ty.toml');
files.delete('/work/project/.venv/bin/python');
files.set('/work/project/pyproject.toml', '[tool.uv]\n');
await run('lp');
assert.ok(latest().commands[0].includes('uv run pytest'));
// Never run stale contents when save is cancelled or fails.
const before = terminals.length;
doc.save = async () => false;
await run('lt');
assert.equal(terminals.length, before);
doc.save = async () => true;
await run('x');
const interactive = latest();
await run('x');
assert.equal(latest(), interactive);
assert.equal(interactive.commands.length, 1);
doc.uri = new Uri(doc.uri.path, 'ssh-remote+other-host');
await run('x');
assert.notEqual(latest(), interactive);
// The terminal runner no longer accepts any Git operation.
const beforeGit = terminals.length;
for (const key of ['gc', 'gb', 'gB', 'gm', 'gs', 'gl']) {
  await run(key);
  assert.equal(terminals.length, beforeGit);
}
assert.equal(warnings.length, 6);
warnings.length = 0;
doc.languageId = 'cpp';
await run('lr');
assert.ok(latest().commands[0].includes('g++ -std=c++20 -g'));
assert.ok(latest().commands[0].includes(' -lpthread && '));
await run('leader_x');
assert.ok(latest().commands[0].includes('insights '));
doc.languageId = 'shellscript';
await run('leader_x');
assert.ok(latest().commands[0].includes('chmod +x '));
doc.languageId = 'markdown';
const terminalCount = terminals.length;
await run('leader_x');
assert.equal(terminals.length, terminalCount);
assert.equal(commands.at(-1)[0], 'markdown.showPreviewToSide');
assert.equal(commands.at(-1)[1], doc.uri);
doc.languageId = 'typst';
const inspectedBeforePreview = inspected.length;
await run('leader_x');
assert.equal(terminals.length, terminalCount);
assert.equal(inspected.length, inspectedBeforePreview);
assert.deepEqual(commands.at(-1), ['typst-preview.preview', doc.uri]);
// Permission/network failures must not silently fall back to a different root.
vscode.workspace.fs.stat = async () => { throw Object.assign(new Error('Denied'), { code: 'NoPermissions' }); };
await assert.rejects(run('lt'), /Denied/);
assert.equal(warnings.length, 0);
console.log('PASS: remote URIs, env selection, nested roots, test targets, save cancellation, host isolation, compilation');
