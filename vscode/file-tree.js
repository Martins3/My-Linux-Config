// Space f t/o: Explorer for files, Source Control for diffs. ft keeps the
// list position; fo selects the diff's file, which the native list only does
// through scm.autoReveal (kept off so switching diffs never moves the list).
const input = vscode.window.tabGroups.activeTabGroup.activeTab?.input;
const diff = input instanceof vscode.TabInputTextDiff ||
  (vscode.TabInputNotebookDiff && input instanceof vscode.TabInputNotebookDiff);
if (!diff) {
  await vscode.commands.executeCommand(args.reveal ? 'revealInExplorer' : 'workbench.view.explorer');
  return;
}
// Staged diffs end in a git: URI, which the native reveal never matches.
const config = vscode.workspace.getConfiguration('scm');
if (!args.reveal || !['file', 'vscode-remote'].includes(input.modified.scheme) || config.get('autoReveal')) {
  await vscode.commands.executeCommand('workbench.scm.focus');
  return;
}
const previous = config.inspect('autoReveal')?.globalValue;
await config.update('autoReveal', true, vscode.ConfigurationTarget.Global);
try {
  // The view reveals the active editor when it becomes visible again.
  await vscode.commands.executeCommand('workbench.action.closeSidebar');
  await vscode.commands.executeCommand('workbench.scm.focus');
} finally {
  await config.update('autoReveal', previous, vscode.ConfigurationTarget.Global);
}
