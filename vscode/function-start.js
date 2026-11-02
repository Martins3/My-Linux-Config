const editor = vscode.window.activeTextEditor;
if (!editor) return;
const document = editor.document;
const origin = editor.selection.active;
const version = document.version;
const symbols = await vscode.commands.executeCommand('vscode.executeDocumentSymbolProvider', document.uri);
// A slow language server must not move the cursor after the user has moved on.
if (vscode.window.activeTextEditor !== editor || document.version !== version ||
    !editor.selection.active.isEqual(origin)) return;
const functions = [];
const kinds = [vscode.SymbolKind.Function, vscode.SymbolKind.Method, vscode.SymbolKind.Constructor];
const visit = entries => {
  for (const symbol of entries || []) {
    const range = symbol.range || symbol.location?.range;
    const uri = symbol.location?.uri;
    if (range && (!uri || uri.toString() === document.uri.toString()) && kinds.includes(symbol.kind)) {
      const line = (symbol.selectionRange || range).start.line;
      functions.push({ range, start: new vscode.Position(line, document.lineAt(line).firstNonWhitespaceCharacterIndex) });
    }
    visit(symbol.children);
  }
};
visit(symbols);
// Prefer the enclosing function over an unrelated nested function above us.
const earlier = functions.filter(fn => fn.start.isBefore(origin));
const enclosing = earlier.filter(fn => fn.range.contains(origin));
const candidates = enclosing.length ? enclosing : earlier;
candidates.sort((a, b) => b.start.compareTo(a.start));
const target = candidates[0]?.start;
if (!target) {
  vscode.window.showInformationMessage(functions.length
    ? '当前位置之前没有函数开头。'
    : '语言服务没有返回函数符号；请确认当前语言扩展已启用。');
  return;
}
editor.selection = new vscode.Selection(target, target);
editor.revealRange(new vscode.Range(target, target), vscode.TextEditorRevealType.InCenterIfOutsideViewport);
