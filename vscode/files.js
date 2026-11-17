// Executed by vscode.eval_async: deduplicate open text files across all groups.
if (args.close) {
  const uri = vscode.window.activeTextEditor?.document.uri;
  if (!uri) return;
  const tabs = vscode.window.tabGroups.all.flatMap(group => group.tabs).filter(tab =>
    tab.input instanceof vscode.TabInputText && tab.input.uri.toString() === uri.toString());
  if (tabs.length) await vscode.window.tabGroups.close(tabs, true);
  return;
}
const current = new Map();
const multiRoot = (vscode.workspace.workspaceFolders?.length ?? 0) > 1;
for (const group of vscode.window.tabGroups.all) {
  for (const tab of group.tabs) {
    if (!(tab.input instanceof vscode.TabInputText)) continue;
    const uri = tab.input.uri;
    // Standalone Index/history snapshots also use TabInputText.
    if (uri.scheme === 'git') continue;
    const key = uri.toString();
    // Like Telescope buffers: show and match the workspace-relative path.
    const label = vscode.workspace.asRelativePath(uri, multiRoot).replaceAll('\\', '/');
    if (!current.has(key)) current.set(key, { label, uri });
  }
}
const files = [...current.values()];
// Capture the destination before showing a picker changes keyboard focus.
const viewColumn = vscode.window.tabGroups.activeTabGroup.viewColumn;
const item = await vscode.window.showQuickPick(files, { placeHolder: '选择文件，在当前编辑组打开' });
if (item) {
  await vscode.window.showTextDocument(item.uri, { viewColumn, preview: false });
}
