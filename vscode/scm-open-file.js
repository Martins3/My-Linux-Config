// SCM list opening is asynchronous. Isolate the previous editor while waiting
// for the focused resource, so e cannot open an unrelated file.
if (globalThis.dotfilesScmOpenFileRunning) return;
globalThis.dotfilesScmOpenFileRunning = true;
let scratch;
let listener;
let timer;
try {
  const document = await vscode.workspace.openTextDocument({ content: '' });
  await vscode.window.showTextDocument(document, { preview: true, preserveFocus: true });
  scratch = vscode.window.tabGroups.activeTabGroup.activeTab;
  const selected = new Promise(resolve => {
    const check = () => {
      const tab = vscode.window.tabGroups.activeTabGroup.activeTab;
      if (tab && tab !== scratch) resolve(tab);
    };
    listener = vscode.window.tabGroups.onDidChangeTabs(check);
    timer = setTimeout(() => resolve(undefined), 10000);
  });
  await vscode.commands.executeCommand('list.selectAndPreserveFocus');
  const tab = await selected;
  if (!tab) return;
  const input = tab.input;
  const uri = input instanceof vscode.TabInputTextDiff || input instanceof vscode.TabInputNotebookDiff
    ? input.modified : input?.uri;
  if (!uri || !['file', 'vscode-remote', 'git'].includes(uri.scheme)) return;
  if (uri.scheme === 'vscode-remote') {
    await vscode.commands.executeCommand('vscode.open', uri, { preview: false, preserveFocus: false });
  } else {
    await vscode.commands.executeCommand('git.openFile', uri);
  }
  await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
} finally {
  listener?.dispose();
  clearTimeout(timer);
  try {
    if (scratch && vscode.window.tabGroups.all.some(group => group.tabs.includes(scratch))) {
      await vscode.window.tabGroups.close(scratch, true);
    }
  } finally {
    globalThis.dotfilesScmOpenFileRunning = false;
  }
}
