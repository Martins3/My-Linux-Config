-- Additional space mappings. Only pure command builders are reused from usr/.
return function(code, root, action)
  local map = vim.keymap.set
  local python = dofile(root .. "/nvim/lua/usr/python.lua")
  local runner = dofile(root .. "/nvim/lua/usr/runner.lua")
  local remote_script = table.concat(vim.fn.readfile(root .. "/vscode/remote-terminal.js"), "\n")
  local function terminal(command, name)
    code.eval_async([[
      const key = 'dotfiles.terminal.' + args.cwd + '.' + args.name + '.' + args.file;
      let terminal = args.interactive ? globalThis[key] : undefined;
      if (!terminal || terminal.exitStatus !== undefined) {
        terminal = vscode.window.createTerminal({ name: args.name, cwd: args.cwd });
        globalThis[key] = terminal;
        terminal.sendText(args.command);
      }
      terminal.show();
    ]], { args = {
      command = command, name = name, cwd = python.project_root(0),
      file = name == "Git file history" and vim.api.nvim_buf_get_name(0) or "",
      interactive = vim.tbl_contains({ "Git status", "Git file history", "IPython", "Yazi" }, name),
    } })
  end
  local function term_map(key, build, name, save, lhs)
    map("n", lhs or ("<space>" .. key), function()
      if code.eval("return vscode.window.activeTextEditor?.document.uri.scheme === 'vscode-remote'") == true then
        code.eval_async(remote_script, { args = { key = key, name = name, save = save or false } })
        return
      end
      local workspace = code.eval([[
        const doc = vscode.window.activeTextEditor?.document;
        return doc && vscode.workspace.getWorkspaceFolder(doc.uri)?.uri.fsPath;
      ]])
      local cwd = workspace or vim.fs.dirname(vim.api.nvim_buf_get_name(0))
      if cwd and cwd ~= "" then vim.api.nvim_set_current_dir(cwd) end
      if save then
        code.call("workbench.action.files.save")
        if code.eval("return vscode.window.activeTextEditor?.document.isDirty") == true then
          return
        end
      end
      local command = build()
      if command then terminal(command, name) end
    end)
  end
  local file = function() return vim.fn.shellescape(vim.api.nvim_buf_get_name(0)) end
  local function git(command)
    -- Always resolve from the current file, not a stale terminal cwd.
    local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(0)) or vim.fn.getcwd()
    return "git -C " .. vim.fn.shellescape(dir) .. " " .. command
  end
  action("<space>ga", "git.stageAll")
  action("<space>gp", "git.push")
  action("<space>gg", "workbench.view.scm")
  -- FIXME 这里 git 配置都相当诡异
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
  action("<space>gx", "git.blame.toggleEditorDecoration")
  action("<space>sg", "workbench.view.scm")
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
  term_map("gc", function() return git("commit --signoff") end, "Git commit")
  for _, key in ipairs({ "gb", "gB" }) do
    term_map(key, function() return git("blame -- " .. file()) end, "Git blame")
  end
  term_map("gm", function()
    return git("blame -L " .. vim.api.nvim_win_get_cursor(0)[1] .. ",+1 -- " .. file())
  end, "Git line blame")
  term_map("gs", function() return git("status --short") .. " && tig status" end, "Git status")
  term_map("gl", function() return "tig -- " .. file() end, "Git file history")
  term_map("x", python.ipython_command, "IPython")
  term_map("lt", python.pytest_command, "pytest file", true)
  term_map("lT", function() return python.pytest_command(python.current_test_target()) end, "pytest nearest", true)
  term_map("lp", function()
    local dir = python.project_root(0)
    return "cd " .. vim.fn.shellescape(dir) .. " && " .. python.pytest_cmd(dir)
  end, "pytest project", true)
  term_map("y", function()
    return "yazi " .. vim.fn.shellescape(vim.fs.dirname(vim.api.nvim_buf_get_name(0)) or vim.fn.getcwd())
  end, "Yazi")
  term_map("lr", function()
    local ft = vim.bo.filetype
    if ft == "python" then return python.run_file_command() end
    if runner[ft] then return runner[ft]():gsub(" %$end$", "") end
    local tools = { sh = "bash", lua = "lua", r = "Rscript", nix = "nix eval -f" }
    if tools[ft] then return tools[ft] .. " " .. file() end
    if ft == "html" then
      code.eval_async("await vscode.env.openExternal(vscode.window.activeTextEditor.document.uri)")
      return
    end
    code.notify("RunFile: no migrated runner for " .. ft)
  end, "Run file", true)
  term_map("leader_x", function()
    local ft = vim.bo.filetype
    if ft == "markdown" then
      code.action("markdown.showPreviewToSide")
    elseif ft == "typst" then
      code.action("typst-preview.preview")
    elseif ft == "sh" or ft == "python" then
      return "chmod +x " .. file()
    elseif ft == "cpp" then
      return runner.command("insights %s", vim.api.nvim_buf_get_name(0)):gsub(" %$end$", "")
    else
      code.notify("当前文件类型尚未迁移 ,x。")
    end
  end, "File action", true, ",x")
  -- Project-specific commands remain in VS Code tasks, rather than guessing.
  action("<space>lR", "workbench.action.tasks.runTask")
  action("<space>ad", "editor.action.trimTrailingWhitespace")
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
