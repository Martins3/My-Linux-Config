// Run with --extensionTestsPath in an isolated VS Code profile/workspace.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const vscode = require('vscode');

exports.run = async () => {
  const folder = vscode.workspace.workspaceFolders[0].uri;
  const report = { checks: [] };
  const wait = ms => new Promise(resolve => setTimeout(resolve, ms));
  try {
    const extension = vscode.extensions.getExtension('asvetliakov.vscode-neovim');
    await extension.activate();
    const uri = vscode.Uri.joinPath(folder, 'prefix.cpp');
    await vscode.workspace.fs.writeFile(uri, Buffer.from('int main() { return 0; }\n'));
    const document = await vscode.workspace.openTextDocument(uri);
    await vscode.window.showTextDocument(document);
    const client = await vscode.commands.executeCommand('_getNeovimClient');
    for (let i = 0; i < 100; i++) {
      if (await client.lua("return vim.fn.exists(':DotfilesFocusWindow')") === 2) break;
      await wait(100);
    }
    assert.equal(await client.lua("return vim.fn.exists(':DotfilesFocusWindow')"), 2);
    await vscode.commands.executeCommand('vscode-neovim.send', '<Esc>');
    await client.lua(`
      _G.dotfiles_prefix_calls = {}
      local code = require('vscode')
      local original = code.action
      code.action = function(command, opts)
        table.insert(_G.dotfiles_prefix_calls, { command = command, opts = opts })
        if command ~= 'workbench.action.tasks.runTask' then return original(command, opts) end
      end
    `);
    const bindings = JSON.parse(await fs.readFile(path.join(__dirname, '../keybindings.json'), 'utf8'));
    const forward = bindings.find(b => b.key === 'space' && b.when.endsWith('sideBarVisible && auxiliaryBarVisible')
      && !b.when.includes('!sideBarVisible'));
    assert.ok(forward);
    const send = async suffix => {
      await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
      await vscode.commands.executeCommand('vscode-neovim.send', '<Esc>');
      // Invoke the exact single-key action selected by native keybindings,
      // followed by the remaining keys as VSCode Neovim receives them.
      await Promise.all([
        vscode.commands.executeCommand(forward.command, forward.args),
        vscode.commands.executeCommand('vscode-neovim.send', suffix),
      ]);
      await wait(150);
    };
    await send('gs');
    const calls = await client.lua('return _G.dotfiles_prefix_calls');
    assert.ok(calls.some(c => c.command === 'runCommands'
      && (Array.isArray(c.opts.args) ? c.opts.args[0] : c.opts.args).commands?.[0] === 'workbench.scm.focus'),
    'Space gs must reach the original SCM mapping');
    report.checks.push('native Space forwarder + gs reaches Source Control');
    await send('lr');
    const tasks = await client.lua('return _G.dotfiles_prefix_calls');
    assert.ok(tasks.some(c => c.command === 'workbench.action.tasks.runTask'
      && c.opts.args[0] === 'Dotfiles: Run C++'), 'Space lr must reach the C++ runner');
    report.checks.push('native Space forwarder + lr reaches the C++ task without executing a build');
    assert.equal(document.getText(), 'int main() { return 0; }\n');
    assert.equal(await client.lua('return vim.g.dotfiles_focus_sidebars'), 3);
    // Check actual focus movement using the same numeric mapping and mask.
    await vscode.commands.executeCommand('workbench.action.splitEditorRight');
    await vscode.commands.executeCommand('workbench.action.focusFirstEditorGroup');
    await wait(100);
    await send('3');
    assert.equal(vscode.window.tabGroups.activeTabGroup.viewColumn, 2);
    assert.equal(vscode.window.tabGroups.all.length, 2);
    report.checks.push('Space 3 focuses the second existing editor group with both sidebars counted');
  } catch (error) {
    report.error = String(error.stack || error);
    throw error;
  } finally {
    await fs.writeFile(path.join(path.dirname(folder.fsPath), 'space-prefix-report.json'), JSON.stringify(report, null, 2));
  }
};
