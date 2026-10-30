// Executed by vscode.eval_async: deduplicate open text files across all groups.
if (args.close) {
  const uri = vscode.window.activeTextEditor?.document.uri;
  if (!uri) return;
  const tabs = vscode.window.tabGroups.all.flatMap(group => group.tabs).filter(tab =>
    tab.input instanceof vscode.TabInputText && tab.input.uri.toString() === uri.toString());
  if (tabs.length) await vscode.window.tabGroups.close(tabs, true);
  return;
}
const files = [];
const seen = new Set();
for (const group of vscode.window.tabGroups.all) {
  for (const tab of group.tabs) {
    if (!(tab.input instanceof vscode.TabInputText)) continue;
    const uri = tab.input.uri;
    if (seen.has(uri.toString())) continue;
    seen.add(uri.toString());
    files.push({ label: `${files.length + 1}: ${tab.label}`, description: uri.fsPath, uri });
  }
}
// Capture the destination before showing a picker changes keyboard focus.
const viewColumn = vscode.window.tabGroups.activeTabGroup.viewColumn;
const item = Number.isInteger(args.index)
  ? files[args.index]
  : await vscode.window.showQuickPick(files, { placeHolder: '选择文件，在当前编辑组打开' });
if (item) {
  await vscode.window.showTextDocument(item.uri, { viewColumn, preview: false });
}
