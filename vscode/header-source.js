// Delegate source/header discovery to the installed C++ language service.
const available = await vscode.commands.getCommands(true);
const command = ['clangd.switchheadersource', 'C_Cpp.SwitchHeaderSource'].find(name => available.includes(name));
if (!command) {
  vscode.window.showInformationMessage('头/源文件切换需要在当前环境安装并启动 clangd 或 Microsoft C/C++ 扩展。');
  return;
}
if (args.split) await vscode.commands.executeCommand(args.split);
await vscode.commands.executeCommand(command);
