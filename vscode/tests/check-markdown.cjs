// Run through VS Code --extensionTestsPath in an isolated workspace/profile.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const vscode = require('vscode');

exports.run = async () => {
  const folder = vscode.workspace.workspaceFolders[0].uri;
  const report = { checks: [] };
  try {
    const prettier = vscode.extensions.getExtension('esbenp.prettier-vscode');
    assert.ok(prettier, 'Prettier must be installed');
    await prettier.activate();
    report.prettierVersion = prettier.packageJSON.version;
    const neovim = vscode.extensions.getExtension('asvetliakov.vscode-neovim');
    assert.ok(neovim, 'VSCode Neovim must be installed');
    await neovim.activate();
    const ruff = vscode.extensions.getExtension('charliermarsh.ruff');
    assert.ok(ruff, 'Load Ruff too, to catch Markdown formatter conflicts');
    await ruff.activate();
    const uri = vscode.Uri.joinPath(folder, 'formatting.md');
    const before = '#   Heading\n\nFirst line of a paragraph\nsecond line stays here.\n\n-   item\n\n|a|long column|\n|-|-|\n|1|222|\n\n```js\nconst  x={a:1,b:2}\n```\n';
    await vscode.workspace.fs.writeFile(uri, Buffer.from(before));
    const document = await vscode.workspace.openTextDocument(uri);
    await vscode.window.showTextDocument(document);
    const settings = vscode.workspace.getConfiguration('editor', document);
    assert.equal(settings.get('defaultFormatter'), 'esbenp.prettier-vscode');
    assert.equal(settings.get('formatOnSave'), false);
    // Wait for Neovim's initial document synchronization before sending keys.
    await new Promise(resolve => setTimeout(resolve, 2000));
    await vscode.commands.executeCommand('vscode-neovim.send', '<Esc>');
    await vscode.commands.executeCommand('vscode-neovim.send', '<Space>lf');
    for (let attempt = 0; attempt < 100 && document.getText() === before; attempt++) {
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    const after = document.getText();
    assert.notEqual(after, before, 'space lf must format the document');
    assert.ok(after.startsWith('# Heading\n'));
    assert.ok(after.includes('\n- item\n'));
    assert.ok(after.includes('First line of a paragraph\nsecond line stays here.'));
    assert.ok(after.includes('```js\nconst  x={a:1,b:2}\n```'));
    const table = after.split('\n').filter(line => line.startsWith('|'));
    assert.equal(table.length, 3);
    assert.equal(new Set(table.map(line => line.length)).size, 1, 'table columns must align');
    report.checks.push('space lf formats headings, lists and tables; prose wrapping and fenced code are preserved');
    await vscode.commands.executeCommand('editor.action.formatDocument');
    assert.equal(document.getText(), after, 'formatting must be idempotent');
    assert.deepEqual(vscode.languages.getDiagnostics(uri), []);
    report.checks.push('formatting is idempotent and has no Markdown lint diagnostics');
    const visualUri = vscode.Uri.joinPath(folder, 'formatting-visual.md');
    await vscode.workspace.fs.writeFile(visualUri, Buffer.from(before));
    const visualDocument = await vscode.workspace.openTextDocument(visualUri);
    await vscode.window.showTextDocument(visualDocument);
    await new Promise(resolve => setTimeout(resolve, 2000));
    // Select only the heading; the table outside the selection must still format.
    await vscode.commands.executeCommand('vscode-neovim.send', '<Esc>ggVj');
    await vscode.commands.executeCommand('vscode-neovim.send', '<Space>lf');
    for (let attempt = 0; attempt < 100 && visualDocument.getText() === before; attempt++) {
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    assert.equal(visualDocument.getText(), after, 'Visual Markdown formatting must format the full document');
    assert.equal(vscode.workspace.getConfiguration('editor', visualDocument).get('defaultFormatter'), 'esbenp.prettier-vscode');
    report.checks.push('Visual space lf formats the full Markdown document with Ruff also active; Prettier remains the default');
    report.before = before;
    report.after = after;
  } catch (error) {
    report.error = String(error.stack || error);
    throw error;
  } finally {
    await fs.writeFile(path.join(path.dirname(folder.fsPath), 'format-report.json'), JSON.stringify(report, null, 2));
  }
};
