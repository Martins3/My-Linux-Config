const editor = vscode.window.activeTextEditor;
if (!editor) return;
const uri = editor.document.uri;
const position = editor.selection.active;
// VS Code's reference command includes declarations and exposes no switch.
const [references, definitions, declarations] = await Promise.all([
  vscode.commands.executeCommand('vscode.executeReferenceProvider', uri, position),
  vscode.commands.executeCommand('vscode.executeDefinitionProvider', uri, position),
  vscode.commands.executeCommand('vscode.executeDeclarationProvider', uri, position),
]);
const excluded = [...(definitions || []), ...(declarations || [])].map(location => ({
  uri: (location.targetUri || location.uri).toString(),
  range: location.targetSelectionRange || location.range,
}));
const usages = (references || []).filter(reference => !excluded.some(location =>
  location.uri === reference.uri.toString() &&
  (location.range.isEqual(reference.range) || reference.range.contains(location.range.start))
));
// Go To uses Peek only for multiple results and closes it when a result is accepted.
// showReferences forces Peek mode even for one result and keeps it open on Enter.
await vscode.commands.executeCommand(
  'editor.action.goToLocations', uri, position, usages, 'peek', '没有找到引用',
);
