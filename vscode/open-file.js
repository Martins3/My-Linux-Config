// Open the Git diff source or resolve the file path passed by Neovim gf.
const input = vscode.window.tabGroups.activeTabGroup.activeTab?.input;
const gitDiff = input instanceof vscode.TabInputTextDiff &&
  [input.original, input.modified].some(uri => uri.scheme === 'git');
if (gitDiff) {
  await vscode.commands.executeCommand('git.openFile');
  return;
}
const editor = vscode.window.activeTextEditor;
if (!editor || !args.path) return;
const source = editor.document.uri.with({ query: '', fragment: '' });
const folder = vscode.workspace.getWorkspaceFolder(source);
const roots = [folder, ...(vscode.workspace.workspaceFolders || [])].filter(Boolean);
const path = args.path.replace(/\\/g, '/');
const absolute = path.startsWith('/') || /^[a-z]:\//i.test(path);
const candidates = absolute
  ? [source.with({ path: /^[a-z]:\//i.test(path) ? '/' + path : path })]
  : [
    ...(source.scheme === 'untitled' ? [] : [vscode.Uri.joinPath(source, '..', path)]),
    ...roots.map(root => vscode.Uri.joinPath(root.uri, path)),
  ];
const seen = new Set();
for (const uri of candidates) {
  if (seen.has(uri.toString())) continue;
  seen.add(uri.toString());
  let stat;
  try {
    stat = await vscode.workspace.fs.stat(uri);
  } catch (error) {
    if (error.code === 'FileNotFound' || error.code === 'FileNotADirectory') continue;
    vscode.window.showWarningMessage('无法打开文件：' + error.message);
    return;
  }
  if (!(stat.type & vscode.FileType.File)) continue;
  if (vscode.window.activeTextEditor !== editor) return;
  await vscode.window.showTextDocument(uri, { viewColumn: editor.viewColumn, preview: false });
  return;
}
vscode.window.showInformationMessage('找不到光标下的文件：' + args.path);
