// Match the whole workspace-relative path, without a separate filename label.
if (!vscode.workspace.workspaceFolders?.length) {
  await vscode.commands.executeCommand('workbench.action.quickOpen');
  return;
}
const viewColumn = vscode.window.tabGroups.activeTabGroup.viewColumn;
// Include remote authority and folder-scoped exclusions so another workspace's
// results never leak into this picker. Cache only the last workspace in memory.
const cacheKey = JSON.stringify(vscode.workspace.workspaceFolders.map(folder => [
  folder.uri.toString(), folder.name,
  vscode.workspace.getConfiguration('files', folder.uri).get('exclude'),
]));
const cached = globalThis.dotfilesFindFilesCache;
const cache = cached?.key === cacheKey ? cached : undefined;
const needsRefresh = !cache || Date.now() - cache.updatedAt >= 30_000;
const cancellation = new vscode.CancellationTokenSource();
const picker = vscode.window.createQuickPick();
picker.placeholder = '按项目相对路径找文件，例如 cutlass → cutlass/simple';
picker.matchOnDescription = false;
picker.matchOnDetail = false;
if (cache) picker.items = cache.items;
picker.busy = needsRefresh;
let selected;
const finished = new Promise(resolve => {
  picker.onDidAccept(() => {
    selected = picker.selectedItems[0];
    if (selected) picker.hide();
  });
  picker.onDidHide(resolve);
});
// Keep remote URIs intact; use VS Code's workspace search rather than local fs.
picker.show();
const search = !needsRefresh ? Promise.resolve() : Promise.resolve()
  .then(() => vscode.workspace.findFiles('**/*', undefined, undefined, cancellation.token))
  .then(uris => {
    if (cancellation.token.isCancellationRequested) return;
    const multiRoot = vscode.workspace.workspaceFolders.length > 1;
    const items = uris.map(uri => ({
      label: vscode.workspace.asRelativePath(uri, multiRoot).replaceAll('\\', '/'),
      uri,
    }));
    globalThis.dotfilesFindFilesCache = { key: cacheKey, items, updatedAt: Date.now() };
    picker.items = items;
    picker.busy = false;
    if (!uris.length) picker.placeholder = '项目中没有可搜索的文件';
  }).catch(error => {
    if (!cancellation.token.isCancellationRequested) {
      vscode.window.showErrorMessage(`搜索项目文件失败：${error.message}`);
      picker.busy = false;
      if (!cache) picker.hide();
    }
  });
try {
  await finished;
} finally {
  cancellation.cancel();
  picker.dispose();
  // Opening a cached selection must not wait for a remote refresh to finish.
  void search.then(() => cancellation.dispose(), () => cancellation.dispose());
}
if (selected) {
  await vscode.window.showTextDocument(selected.uri, { viewColumn, preview: false });
}
