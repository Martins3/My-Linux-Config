-- Run: nvim --headless -u NONE -l vscode/tests/check.lua
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local calls = {}
local evaluations = {}
local remote = false
local dirty = false
local clipboard = { {}, "v" }
local messages = {}
local input_switches = {}
local exepath, system = vim.fn.exepath, vim.system
vim.fn.exepath = function(command)
  if command == "macism" then return "/test/macism" end
  return exepath(command)
end
vim.system = function(command, options, on_exit)
  if command[1] == "/test/macism" then
    input_switches[#input_switches + 1] = command
    return { wait = function() return { code = 0 } end }
  end
  return system(command, options, on_exit)
end
vim.g.vscode = true
local function copy(lines, kind) clipboard = { lines, kind } end
local function paste() return clipboard end
vim.g.vscode_clipboard = {
  name = "check", copy = { ["+"] = copy, ["*"] = copy },
  paste = { ["+"] = paste, ["*"] = paste }, cache_enabled = 0,
}
package.preload.vscode = function()
  return { action = function(command, opts)
    calls[#calls + 1] = { command, opts }
  end,
    call = function(command) calls[#calls + 1] = { command } end,
    eval = function(script)
      if script:find("uri.scheme", 1, true) then return remote end
      if script:find("document.isDirty", 1, true) then return dirty end
      return vim.fn.getcwd()
    end,
    eval_async = function(script, opts) evaluations[#evaluations + 1] = { script, opts } end,
    notify = function(message) messages[#messages + 1] = message end,
  }
end
dofile(root .. "/init.lua")
vim.cmd("runtime plugin/nvim-surround.lua")
local function keys(input)
  vim.api.nvim_feedkeys(vim.keycode(input), "xt", false)
end
local function reset(text)
  keys("<Esc>")
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { text })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
end
local function equal(actual, expected)
  assert(vim.deep_equal(actual, expected), vim.inspect({ actual = actual, expected = expected }))
end
if vim.fn.has("macunix") == 1 then
  for _, transition in ipairs({ "n:i", "n:v", "v:n", "R:n" }) do
    vim.api.nvim_exec_autocmds("ModeChanged", { pattern = transition })
  end
  equal(#input_switches, 0)
  for _, transition in ipairs({ "i:n", "ic:n" }) do
    vim.api.nvim_exec_autocmds("ModeChanged", { pattern = transition })
  end
  equal(#input_switches, 0)
end
reset("hello world")
keys("diw")
equal(vim.api.nvim_get_current_line(), " world")
reset("hello world")
keys("ysiw\"")
equal(vim.api.nvim_get_current_line(), '"hello" world')
reset("hello world")
keys("@j")
equal(vim.api.nvim_get_current_line(), "`hello` world")
reset("hello world")
keys("@k")
equal(vim.api.nvim_get_current_line(), '"hello" world')
reset("abc X def X")
keys("fX")
equal(vim.api.nvim_win_get_cursor(0), { 1, 4 })
reset("abc X def X")
keys("dfX")
equal(vim.api.nvim_get_current_line(), " def X")
reset("abc X def X")
keys("vfXy")
equal(vim.fn.getreg('"'), "abc X")
reset("abc X def X")
keys("tX")
equal(vim.api.nvim_win_get_cursor(0), { 1, 3 })
for _, item in ipairs({
  { "gd", "editor.action.revealDefinition" },
  { "gn", "editor.action.marker.next" },
  { "gN", "editor.action.marker.prev" },
  { ",F", "workbench.action.quickOpen" },
  { ",g", "workbench.action.quickTextSearch" },
  { "<space>ss", "workbench.action.findInFiles" },
  { ",k", "workbench.action.selectTheme" },
  { "ma", "bookmarks.listFromAllFiles" },
  { ",m", "bookmarks.listFromAllFiles" },
  { "mm", "bookmarks.toggle" },
  { "mM", "bookmarks.toggleLabeled" },
  { "cg", "workbench.action.splitEditorRight" },
  { "q", "workbench.action.closeGroup" },
  { "<Tab>", "workbench.action.focusNextGroup" },
  { "<space>lf", "editor.action.formatDocument" },
  { "<space>ga", "git.stageAll" },
  { "<space>gp", "git.push" },
  { "<space>gx", "git.blame.toggleEditorDecoration" },
  { "<space>gh", "git.viewChanges" },
  { "<space>gH", "git.viewStagedChanges" },
  { "<space>gd", "git.openChange" },
  { "<space>gS", "git.stage" },
  { ",hs", "git.diff.stageHunk" },
  { ",hl", "git.stageSelectedRanges" },
  { ",hu", "git.unstageSelectedRanges" },
  { ",hr", "git.revertSelectedRanges" },
  { "<space>ad", "editor.action.trimTrailingWhitespace" },
  { "<space>lR", "workbench.action.tasks.runTask" },
  { "gx", "editor.action.openLink" },
}) do
  keys(item[1])
  equal(calls[#calls][1], item[2])
end
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "needle" })
vim.api.nvim_win_set_cursor(0, { 1, 0 })
keys(",G")
equal(calls[#calls], { "workbench.action.quickOpen", { args = { "%needle" } } })
keys("<space>sS")
equal(calls[#calls], { "workbench.action.findInFiles", { args = { query = "needle" } } })
keys("mc")
equal(calls[#calls], { "runCommands", { args = { commands = { "bookmarksExplorer.focus", "list.focusFirst" } } } })
keys("cm")
equal(calls[#calls], { "runCommands", { args = { commands = {
  "workbench.action.joinAllGroups",
  "workbench.action.closeSidebar",
  "workbench.action.closeAuxiliaryBar",
  "workbench.action.closePanel",
  "workbench.action.focusActiveEditorGroup",
} } } })
equal(vim.fn.maparg(",y", "n"), '"+y')
equal(vim.fn.maparg(",p", "x"), '"+p')
reset("hello world")
keys("viw,y")
equal(vim.fn.getreg("+"), "hello")
keys("viw,a")
equal(calls[#calls][1], "chatgpt.addToThread")
keys("<Esc>")
vim.fn.setreg("+", "#0 0x123 in leaf (a=1)\n#1 root (\n a=2)")
keys(",a")
equal(vim.fn.getreg("+"), "- root\n  - leaf")
equal(messages[#messages], "Backtrace 已整理到系统剪贴板")
keys("viw<space>lf")
equal(calls[#calls][1], "editor.action.formatSelection")
local previous_filetype = vim.bo.filetype
vim.bo.filetype = "markdown"
keys("<Esc>viw<space>lf")
equal(calls[#calls][1], "editor.action.formatDocument")
vim.bo.filetype = previous_filetype
keys("<Esc>viw<space>lc")
equal(calls[#calls][1], "editor.action.commentLine")
keys("<Esc>")
keys("viw<space>gS")
equal(calls[#calls][1], "git.stageSelectedRanges")
keys("<Esc>")
keys("viw,hs")
equal(calls[#calls][1], "git.stageSelectedRanges")
keys("<Esc>viw,hu")
equal(calls[#calls][1], "git.unstageSelectedRanges")
keys("<Esc>")
for key, direction in pairs({ ["]c"] = "next", ["[c"] = "previous" }) do
  keys(key)
  equal(evaluations[#evaluations][2].args.direction, direction)
end
keys(",f")
equal(evaluations[#evaluations][1], table.concat(vim.fn.readfile(root .. "/find-files.js"), "\n"))
keys(",b")
equal(evaluations[#evaluations][2].args, {})
keys("<C-b>")
equal(evaluations[#evaluations][2].args, {})
keys("<space>bd")
equal(evaluations[#evaluations][2].args.close, true)
for key, reveal in pairs({ ["<space>ft"] = false, ["<space>fo"] = true }) do
  keys(key)
  equal(evaluations[#evaluations][1], table.concat(vim.fn.readfile(root .. "/file-tree.js"), "\n"))
  equal(evaluations[#evaluations][2].args, { reveal = reveal })
end
vim.cmd("DotfilesFocusWindow 9 3")
equal(evaluations[#evaluations][1], table.concat(vim.fn.readfile(root .. "/focus-window.js"), "\n"))
equal(evaluations[#evaluations][2].args, { index = 9, sidebars = 3 })
vim.cmd("DotfilesFocusWindow 10 0")
equal(evaluations[#evaluations][2].args, { index = 10, sidebars = 0 })
vim.g.dotfiles_focus_sidebars = 3
keys("<space>1")
equal(evaluations[#evaluations][2].args, { index = 1, sidebars = 3 })
keys("<space>0")
equal(evaluations[#evaluations][2].args, { index = 10, sidebars = 3 })
keys("<Cmd>lua vim.g.dotfiles_focus_sidebars = 1<CR><space>2")
equal(evaluations[#evaluations][2].args, { index = 2, sidebars = 1 })
local count = #calls
keys("cahjq")
equal(#calls, count + 2)
equal(calls[count + 1][1], "workbench.action.increaseViewWidth")
equal(calls[count + 2][1], "workbench.action.increaseViewHeight")
vim.cmd("DotfilesResizeView")
equal(evaluations[#evaluations][1], table.concat(vim.fn.readfile(root .. "/resize-view.js"), "\n"))
equal(evaluations[#evaluations][2].args, { stop = false })
vim.cmd("DotfilesResizeView!")
equal(evaluations[#evaluations][2].args, { stop = true })
vim.api.nvim_buf_set_name(0, vim.fn.getcwd() .. "/a file's test.py")
-- Execution and Git use the same native actions locally and remotely.
for _, is_remote in ipairs({ false, true }) do
  remote = is_remote
  local before = #evaluations
  local cwd = vim.fn.getcwd()
  for lhs, command in pairs({
    ["<space>lt"] = "testing.runCurrentFile", ["<space>lT"] = "testing.runAtCursor",
    ["<space>lp"] = "testing.runAll", ["<space>x"] = "python.startREPL",
    ["<space>lR"] = "workbench.action.tasks.runTask",
  }) do
    keys(lhs)
    equal(calls[#calls][1], command)
  end
  keys("<space>y")
  equal(calls[#calls], { "workbench.action.tasks.runTask", { args = { "Dotfiles: Yazi" } } })
  vim.bo.filetype = "python"
  keys("<space>lr")
  equal(calls[#calls][1], "python.execInTerminal")
  for ft, label in pairs({ c = "C", cpp = "C++", cuda = "CUDA", sh = "Shell", lua = "Lua", r = "R", nix = "Nix" }) do
    vim.bo.filetype = ft
    keys("<space>lr")
    equal(calls[#calls], { "workbench.action.tasks.runTask", { args = { "Dotfiles: Run " .. label } } })
  end
  vim.bo.filetype = "html"
  keys("<space>lr")
  equal(calls[#calls], { "workbench.action.tasks.runTask" })
  equal(#evaluations, before)
  equal(vim.fn.getcwd(), cwd)
  keys("<space>gs")
  equal(calls[#calls], { "runCommands", { args = { commands = {
    "workbench.scm.focus", "workbench.scm.action.focusNextResourceGroup",
  } } } })
  equal(#evaluations, before)
  keys("<space>gl")
  local script = evaluations[#evaluations][1]
  assert(script:find("files.openTimeline", 1, true))
  assert(script:find("activeTextEditor?.document.uri", 1, true))
  assert(not script:find("createTerminal", 1, true))
end
remote = false
vim.bo.filetype = "markdown"
keys(",x")
local preview_script = evaluations[#evaluations][1]
assert(preview_script:find("markdown.showPreviewToSide", 1, true))
assert(preview_script:find("showTextDocument(document, { viewColumn, selection, preserveFocus: false })", 1, true))
vim.bo.filetype = "typst"
keys(",x")
equal(calls[#calls][1], "typst-preview.preview")
vim.bo.filetype = "python"
keys(",x")
equal(calls[#calls], { "workbench.action.tasks.runTask", { args = { "Dotfiles: Make executable" } } })
vim.bo.filetype = "cpp"
keys(",x")
equal(calls[#calls], { "workbench.action.tasks.runTask", { args = { "Dotfiles: C++ Insights" } } })
-- A cancelled/failed save must not launch a preview or a file action.
dirty = true
local before_calls, before_evals = #calls, #evaluations
keys(",x")
equal(#calls, before_calls + 1)
equal(calls[#calls][1], "workbench.action.files.save")
equal(#evaluations, before_evals)
dirty = false
keys("<space>q")
assert(evaluations[#evaluations][1]:find("vscode.window.terminals.length", 1, true))
equal(vim.lsp.get_clients(), {})
for _, module in ipairs({ "lazy", "usr", "cmp", "mason", "nvim-tree", "telescope" }) do
  assert(not package.loaded[module], "Unexpected module: " .. module)
end
-- Prevent new space mappings from silently disappearing in the migration.
local groups = { a = true, b = true, c = true, f = true, g = true, l = true, s = true, t = true }
local pending = {
  at = true,
  tb = true, tg = true, tm = true, tr = true, ts = true, tt = true,
}
-- Source/header switching, Git commit and unused terminal blame mappings were removed.
local removed = { cc = true, ch = true, cv = true, gB = true, gm = true, gc = true, gg = true, sg = true }
for suffix in pairs(removed) do
  equal(vim.fn.maparg(" " .. suffix, "n"), "")
end
local seen, migrated, missing = {}, 0, 0
for _, name in ipairs({ "which-key.lua", "toggleterm.lua", "util.lua" }) do
  local content = table.concat(vim.fn.readfile(root .. "/../nvim/lua/usr/" .. name), "\n")
  for suffix in content:gmatch('"<space>([^"\n]+)"') do
    if not seen[suffix] and not groups[suffix] and not removed[suffix] then
      seen[suffix] = true
      local exists = vim.fn.maparg(" " .. suffix, "n") ~= ""
      assert(exists or pending[suffix], "Unclassified migration omission: <space>" .. suffix)
      if exists then migrated = migrated + 1 else missing = missing + 1 end
    end
  end
end
print("PASS: editing, macros, Leap n/x/o, bridge, isolation; space mappings: " .. migrated .. " migrated, " .. missing .. " documented pending")
vim.cmd("qa!")
