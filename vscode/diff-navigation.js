// Cycle open Git diff tabs in native tab/group order, skipping source files.
const navigate = async () => {
  const groups = vscode.window.tabGroups;
  const current = groups.activeTabGroup.activeTab;
  const tabs = groups.all.flatMap(group => group.tabs.map(tab => ({ tab, group }))).filter(({ tab }) => {
    const input = tab.input;
    return (input instanceof vscode.TabInputTextDiff ||
      (vscode.TabInputNotebookDiff && input instanceof vscode.TabInputNotebookDiff)) &&
      [input.original, input.modified].some(uri => uri.scheme === 'git');
  });
  const index = tabs.findIndex(({ tab }) => tab === current);
  if (index < 0 || tabs.length < 2) return;
  const target = tabs[(index + args.direction + tabs.length) % tabs.length];
  const { original, modified } = target.tab.input;
  // Preserve the exact revision pair (including Index vs Working Tree), remote
  // authority and destination group; opening only modified would lose the diff.
  await vscode.commands.executeCommand('vscode.diff', original, modified, target.tab.label, {
    viewColumn: target.group.viewColumn, preview: false,
  });
};
// Repeated Shift+J/K should advance from the result of the previous open.
globalThis.dotfilesGitDiffNavigation = (globalThis.dotfilesGitDiffNavigation ?? Promise.resolve())
  .catch(() => {}).then(navigate);
await globalThis.dotfilesGitDiffNavigation;
