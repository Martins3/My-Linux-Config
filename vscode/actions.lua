-- Additional mappings delegate execution to VS Code extensions and Tasks.
return function(code, action)
  local map = vim.keymap.set
  local function task(label)
    code.action("workbench.action.tasks.runTask", { args = { label } })
  end
  action("<space>ga", "git.stageAll")
  action("<space>gp", "git.push")
  action("<space>gh", "git.viewChanges")
  action("<space>gH", "git.viewStagedChanges")
  action("<space>gd", "git.openChange")
  action("<space>gS", "git.stage")
  action("<space>gS", "git.stageSelectedRanges", "x")
  action(",hs", "git.diff.stageHunk")
  action(",hs", "git.stageSelectedRanges", "x")
  action(",hl", "git.stageSelectedRanges")
  action(",hu", "git.unstageSelectedRanges", { "n", "x" })
  -- Despite its name, VS Code reverts whole hunks intersecting the selection.
  action(",hr", "git.revertSelectedRanges")
  action("<space>gb", "gitlens.toggleFileBlame")
  action("<space>gx", "git.blame.toggleEditorDecoration")
  action("<space>gs", "runCommands", "n", { commands = {
    "workbench.scm.focus", "workbench.scm.action.focusNextResourceGroup",
  } })
  map("n", "<space>gl", function()
    code.eval_async([[
      const uri = vscode.window.activeTextEditor?.document.uri;
      if (uri) await vscode.commands.executeCommand('files.openTimeline', uri);
    ]])
  end, { desc = "Current file history in Timeline" })
  for key, direction in pairs({ ["]c"] = "next", ["[c"] = "previous" }) do
    map("n", key, function()
      code.eval_async([[
        const tab = vscode.window.tabGroups.activeTabGroup.activeTab;
        const prefix = tab?.input instanceof vscode.TabInputTextDiff
          ? 'workbench.action.compareEditor.' : 'workbench.action.editor.';
        await vscode.commands.executeCommand(prefix + args.direction + 'Change');
      ]], { args = { direction = direction } })
    end, { desc = "Go to " .. direction .. " Git change" })
  end
  action("<space>x", "python.startREPL")
  action("<space>lt", "testing.runCurrentFile")
  action("<space>lT", "testing.runAtCursor")
  action("<space>lp", "testing.runAll")
  action("<space>y", "workbench.action.tasks.runTask", "n", { "Dotfiles: Yazi" })
  map("n", "<space>lr", function()
    local ft = vim.bo.filetype
    if ft == "python" then
      code.action("python.execInTerminal")
    else
      local labels = {
        c = "C", cpp = "C++", cuda = "CUDA", sh = "Shell", lua = "Lua", r = "R", nix = "Nix",
      }
      if labels[ft] then task("Dotfiles: Run " .. labels[ft])
      else code.action("workbench.action.tasks.runTask") end
    end
  end, { desc = "Run file with Python or a VS Code Task" })
  map("n", ",x", function()
    code.call("workbench.action.files.save")
    if code.eval("return vscode.window.activeTextEditor?.document.isDirty") == true then return end
    local ft = vim.bo.filetype
    if ft == "markdown" then
      code.eval_async([[
        const editor = vscode.window.activeTextEditor;
        if (!editor) return;
        const { document, viewColumn, selection } = editor;
        await vscode.commands.executeCommand('markdown.showPreviewToSide', document.uri);
        await vscode.window.showTextDocument(document, { viewColumn, selection, preserveFocus: false });
      ]])
    elseif ft == "typst" then
      code.action("typst-preview.preview")
    elseif ft == "sh" or ft == "python" then
      task("Dotfiles: Make executable")
    elseif ft == "cpp" then
      task("Dotfiles: C++ Insights")
    else
      code.notify("当前文件类型尚未迁移 ,x。")
    end
  end, { desc = "Preview or run a file action" })
  -- Project-specific commands use Tasks supplied by the project or its extensions.
  action("<space>lR", "workbench.action.tasks.runTask")
  action("<space>ad", "editor.action.trimTrailingWhitespace")
  -- Same dict.cn lookup as terminal <space>at; the result goes to a notification.
  map("n", "<space>at", function()
    local word = vim.fn.expand("<cword>")
    if word == "" then return end
    require("translator.dictionary").lookup(word, function(entry, err)
      if err then
        code.notify(err)
        return
      end
      local text = {}
      for _, chunk in ipairs(require("translator").format_entry(entry)) do table.insert(text, chunk[1]) end
      code.notify(table.concat(text))
    end)
  end, { desc = "Translate word under cursor" })
  map("n", "ca", function()
    local commands = {
      h = "workbench.action.increaseViewWidth", l = "workbench.action.decreaseViewWidth",
      j = "workbench.action.increaseViewHeight", k = "workbench.action.decreaseViewHeight",
    }
    code.eval_async([[
      globalThis.dotfilesResizeStatus?.dispose();
      globalThis.dotfilesResizeStatus = vscode.window.setStatusBarMessage('调整窗口: h/l 宽度，j/k 高度，Esc/q 退出');
    ]])
    while true do
      local ok, key = pcall(vim.fn.getcharstr)
      if not ok or key == "\027" or key == "\r" or key == "\n" or key == "\003" or key == "q" then break end
      if commands[key] then
        code.call(commands[key])
      else
        vim.api.nvim_feedkeys(key, "im", false)
        break
      end
    end
    code.eval_async("globalThis.dotfilesResizeStatus?.dispose()")
  end, { desc = "Resize group with hjkl" })
  map("n", "<space>aa", function()
    code.eval_async([[
      const editor = vscode.window.activeTextEditor;
      if (!editor) return;
      const uuid = 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, c => {
        const r = Math.floor(Math.random() * 16);
        return (c === 'x' ? r : (r & 3) | 8).toString(16);
      });
      await editor.edit(edit => edit.insert(editor.selection.active, '<!-- ' + uuid + ' -->'));
    ]])
  end)
  map("n", "<space>bc", function()
    code.eval_async([[
      const visible = new Set(vscode.window.visibleTextEditors.map(e => e.document.uri.toString()));
      const tabs = vscode.window.tabGroups.all.flatMap(g => g.tabs).filter(t =>
        !t.isDirty && t.input instanceof vscode.TabInputText && !visible.has(t.input.uri.toString()));
      if (tabs.length) await vscode.window.tabGroups.close(tabs, true);
    ]])
  end)
  for key, column in pairs({ t7 = 75, t8 = 81 }) do
    map("n", "<space>" .. key, function()
      local rulers = code.get_config("editor.rulers") or {}
      local enabled = false
      for _, ruler in ipairs(rulers) do
        if ruler == column or (type(ruler) == "table" and ruler.column == column) then enabled = true end
      end
      code.update_config("editor.rulers", enabled and {} or { column }, "global")
    end)
  end
  map("n", "<space>q", function()
    code.eval_async([[
      if (vscode.window.terminals.length) {
        vscode.window.showWarningMessage('Close terminals before quitting: active jobs cannot be classified safely.');
        return;
      }
      if (await vscode.workspace.saveAll(true)) {
        await vscode.commands.executeCommand('workbench.action.closeWindow');
      }
    ]])
  end)
end
