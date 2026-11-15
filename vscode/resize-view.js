// Native views keep keyboard focus; Neovim's getcharstr cannot read their keys.
globalThis.dotfilesResizeView?.dispose();
if (args.stop) return;

const disposables = [];
const state = {
  dispose() {
    if (globalThis.dotfilesResizeView !== state) return;
    globalThis.dotfilesResizeView = undefined;
    for (const disposable of disposables) disposable.dispose();
    void vscode.commands.executeCommand('setContext', 'dotfiles.resizeView', false);
  },
};
globalThis.dotfilesResizeView = state;
await vscode.commands.executeCommand('setContext', 'dotfiles.resizeView', true);
if (globalThis.dotfilesResizeView !== state) return;
disposables.push(
  vscode.window.setStatusBarMessage('调整窗口: h/j 增大，l/k 缩小，Esc/q/Enter 退出'),
  vscode.window.onDidChangeActiveTextEditor(() => state.dispose()),
  vscode.window.onDidChangeTextEditorSelection(() => state.dispose()),
  vscode.window.onDidChangeWindowState(window => { if (!window.focused) state.dispose(); }),
);
