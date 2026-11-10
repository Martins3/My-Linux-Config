// list.select does not await the SCM item's asynchronous open command. Use an
// empty preview as a sentinel so an old editor can never become the Git target.
if (globalThis.dotfilesScmStageRunning) return;
globalThis.dotfilesScmStageRunning = true;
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
  // Preserve the list focus and its selected item while opening the file.
  await vscode.commands.executeCommand('list.selectAndPreserveFocus');
  const tab = await selected;
  if (!tab) return;
  const input = tab.input;
  const uri = input instanceof vscode.TabInputTextDiff || input instanceof vscode.TabInputNotebookDiff
    ? input.modified : input?.uri;
  if (!uri || !['file', 'vscode-remote', 'git'].includes(uri.scheme)) return;
  let staged = false;
  if (uri.scheme === 'git') {
    const metadata = JSON.parse(uri.query);
    if (metadata.ref === '' || metadata.ref === 'index') {
      staged = true;
    } else if (metadata.ref === 'HEAD') {
      // Deleted files open HEAD as a single editor in either SCM group.
      const extension = vscode.extensions.getExtension('vscode.git');
      const api = (await extension?.activate())?.getAPI(1);
      const repository = api?.getRepository(vscode.Uri.file(metadata.path));
      if (!repository) return;
      const matches = change => change.uri.fsPath === metadata.path;
      if (repository.state.workingTreeChanges.some(matches)) staged = false;
      else if (repository.state.indexChanges.some(matches)) staged = true;
      else return;
    } else if (metadata.ref !== 'wt') {
      return;
    }
  }
  // These commands use the explicit URI, including the index revision, and
  // work even when one file appears in both Changes and Staged Changes.
  await vscode.commands.executeCommand(staged ? 'git.unstageFile' : 'git.stageFile', uri);
} finally {
  listener?.dispose();
  clearTimeout(timer);
  try {
    if (scratch && vscode.window.tabGroups.all.some(group => group.tabs.includes(scratch))) {
      await vscode.window.tabGroups.close(scratch, true);
    }
  } finally {
    try {
      await vscode.commands.executeCommand('workbench.scm.focus');
      await vscode.commands.executeCommand('workbench.scm.action.focusNextResourceGroup');
    } finally {
      globalThis.dotfilesScmStageRunning = false;
    }
  }
}
