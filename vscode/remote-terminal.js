// Run inside vscode.eval_async. Use remote URIs throughout; never inspect the
// remote filesystem through the local Neovim process.
const editor = vscode.window.activeTextEditor;
if (!editor || editor.document.uri.scheme !== 'vscode-remote') {
  vscode.window.showWarningMessage('此命令需要已打开的远程文件。');
  return;
}
const doc = editor.document;
if (args.save && (!await doc.save() || doc.isDirty)) return;
const uri = doc.uri;
if (args.key === 'leader_x' && doc.languageId === 'markdown') {
  await vscode.commands.executeCommand('markdown.showPreviewToSide', uri);
  return;
}
if (args.key === 'leader_x' && doc.languageId === 'typst') {
  await vscode.commands.executeCommand('typst-preview.preview', uri);
  return;
}
const directory = path => path.slice(0, path.lastIndexOf('/')) || '/';
const parent = value => value.with({ path: directory(value.path) });
const child = (value, name) => vscode.Uri.joinPath(value, name);
const exists = async value => {
  try { await vscode.workspace.fs.stat(value); return true; }
  catch (error) { if (error.code === 'FileNotFound') return false; throw error; }
};
const quote = text => "'" + text.replaceAll("'", "'\\''") + "'";
const workspace = vscode.workspace.getWorkspaceFolder(uri)?.uri;
let root = parent(uri);
// Match usr/python.lua: nearest ty.toml/.venv/.git wins.
for (let dir = root; ; dir = parent(dir)) {
  const markers = await Promise.all(['ty.toml', '.venv', '.git'].map(name => exists(child(dir, name))));
  if (markers.some(Boolean)) { root = dir; break; }
  if (dir.path === '/' || (workspace && dir.path === workspace.path)) {
    root = workspace || root;
    break;
  }
}
const file = quote(uri.path);
const cwd = quote(root.path);
const git = suffix => `git -C ${cwd} ${suffix}`;
const python = async tool => {
  const name = tool === 'pytest' ? 'python' : tool;
  const binary = child(root, '.venv/bin/' + name);
  if (await exists(binary)) return quote(binary.path) + (tool === 'pytest' ? ' -m pytest' : '');
  let uv = await exists(child(root, 'uv.lock'));
  if (!uv && await exists(child(root, 'pyproject.toml'))) {
    const bytes = await vscode.workspace.fs.readFile(child(root, 'pyproject.toml'));
    uv = /^\s*\[tool\.uv[\].]/m.test(new TextDecoder().decode(bytes));
  }
  const fallback = tool === 'python' ? 'python3' : tool === 'pytest' ? 'python3 -m pytest' : 'ipython';
  return uv ? `uv run ${tool}` : fallback;
};
const nearestTest = () => {
  const lines = doc.getText().split('\n');
  let found;
  for (let i = editor.selection.active.line; i >= 0; i--) {
    const test = lines[i].match(/^(\s*)(?:async\s+)?def\s+(test\w*)\s*\(/);
    const cls = lines[i].match(/^\s*class\s+(Test\w*)\s*[(:]/);
    if (test) { found = { line: i, indent: test[1].length, name: test[2] }; break; }
    if (cls) return uri.path + '::' + cls[1];
  }
  if (!found) return uri.path;
  for (let i = found.line - 1; i >= 0; i--) {
    const cls = lines[i].match(/^(\s*)class\s+(Test\w*)\s*[(:]/);
    if (cls && cls[1].length < found.indent) return uri.path + '::' + cls[2] + '::' + found.name;
  }
  return uri.path + '::' + found.name;
};
let command;
switch (args.key) {
  case 'gc': command = git('commit --signoff'); break;
  case 'gb': case 'gB': command = git('blame -- ' + file); break;
  case 'gm': command = git(`blame -L ${editor.selection.active.line + 1},+1 -- ${file}`); break;
  case 'gs': command = 'tig status'; break;
  case 'gl': command = 'tig -- ' + file; break;
  case 'x': command = await python('ipython'); break;
  case 'lt': command = await python('pytest') + ' ' + file; break;
  case 'lT': command = await python('pytest') + ' ' + quote(nearestTest()); break;
  case 'lp': command = await python('pytest'); break;
  case 'y': command = 'yazi ' + quote(directory(uri.path)); break;
  case 'leader_x':
    if (['python', 'shellscript'].includes(doc.languageId)) command = 'chmod +x ' + file;
    else if (doc.languageId === 'cpp') command = 'insights ' + file;
    break;
  case 'lr': {
    const type = doc.languageId;
    if (type === 'python') command = await python('python') + ' ' + file;
    else if (['c', 'cpp', 'cuda-cpp', 'cuda'].includes(type)) {
      const output = quote(uri.path.replace(/\.[^/.]+$/, '') + '.out');
      const compiler = type === 'c' ? 'gcc -Wall -fno-omit-frame-pointer -pg -g' :
        type === 'cpp' ? 'g++ -std=c++20 -g' : 'nvcc -std=c++17 -O2 -g';
      const libraries = type === 'c' ? ' -lpthread -lm' : type === 'cpp' ? ' -lpthread' : '';
      command = `cd ${quote(directory(uri.path))} && ${compiler} ${file} -o ${output}${libraries} && ${output}`;
    } else {
      const tool = { shellscript: 'bash', lua: 'lua', r: 'Rscript', nix: 'nix eval -f' }[type];
      if (tool) command = tool + ' ' + file;
    }
    break;
  }
}
if (!command) {
  vscode.window.showInformationMessage('此远程文件没有迁移后的运行器；使用空格 lR 选择项目 Task。');
  return;
}
const interactive = ['gs', 'gl', 'x', 'y'].includes(args.key);
const key = `dotfiles.remote.${root.toString()}.${args.name}.${args.key === 'gl' ? uri.toString() : ''}`;
let terminal = interactive ? globalThis[key] : undefined;
if (!terminal || terminal.exitStatus !== undefined) {
  terminal = vscode.window.createTerminal({ name: args.name, cwd: root });
  globalThis[key] = terminal;
  terminal.sendText(`cd ${cwd} && ${command}`);
}
terminal.show();
