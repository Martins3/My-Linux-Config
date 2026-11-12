// Side bar visibility comes from native keybinding contexts; the extension API
// only enumerates editor groups. Mask: 1 = primary, 2 = secondary side bar.
const groups = [...vscode.window.tabGroups.all].sort((a, b) => a.viewColumn - b.viewColumn);
const primaryOnRight = vscode.workspace.getConfiguration('workbench').get('sideBar.location', 'left') === 'right';
const primary = args.sidebars & 1 ? 'workbench.action.focusSideBar' : undefined;
const secondary = args.sidebars & 2 ? 'workbench.action.focusAuxiliaryBar' : undefined;
const targets = [
  ...(primaryOnRight ? [secondary] : [primary]).filter(Boolean),
  ...groups,
  ...(primaryOnRight ? [primary] : [secondary]).filter(Boolean),
];
const target = targets[args.index - 1];
if (!target) return;
if (typeof target === 'string') {
  await vscode.commands.executeCommand(target);
  return;
}
// Focusing an editor group by ordinal can create missing groups. Cycle only
// through existing groups, including empty ones, and restore editor focus even
// when the requested group is already active behind a side bar.
await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
for (let i = 0; i < groups.length; i++) {
  if (vscode.window.tabGroups.activeTabGroup === target) break;
  if (!vscode.window.tabGroups.all.includes(target)) break;
  await vscode.commands.executeCommand('workbench.action.focusNextGroup');
}
