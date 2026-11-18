-- Independent entry: never source usr/init.lua or the terminal plugin manager.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
local plugins = vim.fn.stdpath("data") .. "/vscode-plugins"
for _, name in ipairs({ "leap.nvim", "nvim-surround", "translator.nvim" }) do
  assert(vim.fn.isdirectory(plugins .. "/" .. name) == 1, "Run python3 vscode/install.py first: " .. name)
  vim.opt.runtimepath:prepend(plugins .. "/" .. name)
end

vim.g.mapleader = ","
vim.opt.timeoutlen = 300
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.iskeyword:append("-")
vim.opt.whichwrap = "bs<>[]hl"
vim.opt.formatoptions:remove({ "c", "r", "o" })
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.writebackup = false
vim.opt.belloff = "all"

require("nvim-surround").setup()
-- Keep cs for horizontal splitting, including after plugin startup runs.
vim.g.nvim_surround_no_normal_mappings = true
for lhs, rhs in pairs({
  ys = "normal", yss = "normal-cur", yS = "normal-line",
  ySS = "normal-cur-line", ds = "delete", cS = "change-line",
}) do
  vim.keymap.set("n", lhs, "<Plug>(nvim-surround-" .. rhs .. ")")
end
vim.cmd("runtime plugin/init.lua") -- Leap's <Plug> mappings
dofile(root .. "/nvim/lua/usr/ft.lua")
local map = vim.keymap.set
map({ "n", "x", "o" }, "s", "<Plug>(leap)")
map("n", "S", "<Plug>(leap-from-window)")
vim.api.nvim_set_hl(0, "LeapBackdrop", { fg = "grey" })
vim.fn.setreg("j", "ysiw`" .. vim.keycode("<Esc>"))
vim.fn.setreg("k", 'ysiw"' .. vim.keycode("<Esc>"))
map("n", "<leader>q", "q")
for key, rhs in pairs({ y = '"+y', p = '"+p', d = '"+d' }) do
  map({ "n", "x" }, "<leader>" .. key, rhs)
end

-- This also permits headless inspection without starting a VS Code instance.
if not vim.g.vscode then
  return
end
local code = require("vscode")
local resize_view_script = table.concat(vim.fn.readfile(root .. "/vscode/resize-view.js"), "\n")
vim.api.nvim_create_user_command("DotfilesResizeView", function(opts)
  code.eval_async(resize_view_script, { args = { stop = opts.bang } })
end, { bang = true })
-- The native editor limit also counts SCM diffs and evicts source files.
code.eval_async(table.concat(vim.fn.readfile(root .. "/vscode/buffer-limit.js"), "\n"), { args = { limit = 12 } })
local scm_stage_script = table.concat(vim.fn.readfile(root .. "/vscode/scm-stage.js"), "\n")
vim.api.nvim_create_user_command("DotfilesSCMToggleStage", function()
  code.eval_async(scm_stage_script)
end, {})
local scm_open_file_script = table.concat(vim.fn.readfile(root .. "/vscode/scm-open-file.js"), "\n")
vim.api.nvim_create_user_command("DotfilesSCMOpenFile", function()
  code.eval_async(scm_open_file_script)
end, {})
local diff_navigation_script = table.concat(vim.fn.readfile(root .. "/vscode/diff-navigation.js"), "\n")
vim.api.nvim_create_user_command("DotfilesGitDiffNavigate", function(opts)
  code.eval_async(diff_navigation_script, { args = { direction = tonumber(opts.args) } })
end, { nargs = 1 })
vim.g.clipboard = vim.g.vscode_clipboard
local backtrace = dofile(root .. "/nvim/lua/usr/backtrace.lua")
map("n", ",a", function()
  local ok, content = pcall(vim.fn.getreg, "+")
  if not ok then
    code.notify("无法读取系统剪贴板：" .. tostring(content))
    return
  end
  local output, err = backtrace.format(content)
  if output then
    vim.fn.setreg("+", output)
    code.notify("Backtrace 已整理到系统剪贴板")
  else
    code.notify(err)
  end
end, { desc = "Format clipboard backtrace" })
local function action(keys, command, modes, args)
  map(modes or "n", keys, function()
    code.action(command, args and { args = args } or nil)
  end, { desc = command })
end

-- Keep editor leader chords in Neovim so they do not intercept ,y/,p/,d.
action(",a", "chatgpt.addToThread", "x")

for key, command in pairs({
  [",F"] = "workbench.action.quickOpen",
  [",c"] = "workbench.action.openRecent",
  [",g"] = "workbench.action.quickTextSearch",
  [",o"] = "workbench.action.gotoSymbol",
  [",s"] = "workbench.action.showAllSymbols",
  [",k"] = "workbench.action.selectTheme",
  -- Migrate bookmarks.nvim keys; mm marks immediately, mM adds a note.
  ["ma"] = "bookmarks.listFromAllFiles",
  ["mm"] = "bookmarks.toggle",
  ["mM"] = "bookmarks.toggleLabeled",
  ["<space>fs"] = "workbench.action.files.save",
  ["<space>dt"] = "workbench.view.debug",
  ["q"] = "workbench.action.closeGroup",
  ["cg"] = "workbench.action.splitEditorRight",
  ["cs"] = "workbench.action.splitEditorDown",
  ["cn"] = "outline.focus",
  ["<Tab>"] = "workbench.action.focusNextGroup",
  ["gd"] = "editor.action.revealDefinition",
  ["gD"] = "editor.action.revealDeclaration",
  ["gi"] = "editor.action.goToImplementation",
  ["K"] = "editor.action.showHover",
  ["gx"] = "editor.action.openLink",
  ["gw"] = "workbench.actions.view.problems",
  ["gn"] = "editor.action.marker.next",
  ["gN"] = "editor.action.marker.prev",
  ["<space>lj"] = "editor.action.marker.next",
  ["<space>lk"] = "editor.action.marker.prev",
  ["<space>lq"] = "workbench.actions.view.problems",
  ["<space>la"] = "editor.action.quickFix",
  ["<space>ln"] = "editor.action.rename",
  ["<space>ls"] = "editor.action.triggerParameterHints",
  ["<space>sb"] = "actions.find",
  ["<space>sp"] = "workbench.action.replaceInFiles",
  ["<space>tw"] = "editor.action.toggleWordWrap",
  ["<space>i"] = "workbench.action.navigateForward",
  ["<C-o>"] = "workbench.action.navigateBack",
}) do
  action(key, command)
end
-- Highlight an item so the list focus is visible; j/k/q/Tab are in keybindings.json.
action("mc", "runCommands", "n", { commands = { "bookmarksExplorer.focus", "list.focusFirst" } })
action("cm", "runCommands", "n", { commands = {
  "workbench.action.joinAllGroups",
  "workbench.action.closeSidebar",
  "workbench.action.closeAuxiliaryBar",
  "workbench.action.closePanel",
  "workbench.action.focusActiveEditorGroup",
} })
-- Ctrl-I is handled by VS Code keybindings; Neovim aliases it to Tab.
local open_file_script = table.concat(vim.fn.readfile(root .. "/vscode/open-file.js"), "\n")
map("n", "gf", function()
  code.eval_async(open_file_script, { args = { path = vim.fn.expand("<cfile>") } })
end, { desc = "Open Git diff source / file path under cursor" })
local files_script = table.concat(vim.fn.readfile(root .. "/vscode/files.js"), "\n")
local find_files_script = table.concat(vim.fn.readfile(root .. "/vscode/find-files.js"), "\n")
map("n", ",f", function()
  code.eval_async(find_files_script)
end, { desc = "Find files by workspace-relative path" })
local references_script = table.concat(vim.fn.readfile(root .. "/vscode/references.js"), "\n")
local function_start_script = table.concat(vim.fn.readfile(root .. "/vscode/function-start.js"), "\n")
-- Migrate the function-start motion from nvim/lua/usr/nvim-treesitter.lua.
map("n", "gj", function()
  code.eval_async(function_start_script)
end, { desc = "Go to start of enclosing/previous function" })
map("n", "gr", function()
  code.eval_async(references_script)
end, { desc = "Go to references (exclude definitions)" })
map("n", "<space>bd", function()
  code.eval_async(files_script, { args = { close = true } })
end, { desc = "Delete current file buffer from all groups" })
for _, key in ipairs({ ",b", "<C-b>" }) do
  map("n", key, function()
    code.eval_async(files_script, { args = {} })
  end, { desc = "Files across all editor groups" })
end
local focus_window_script = table.concat(vim.fn.readfile(root .. "/vscode/focus-window.js"), "\n")
-- Native Space+digit bindings supply the current visibility of both side bars.
vim.api.nvim_create_user_command("DotfilesFocusWindow", function(opts)
  code.eval_async(focus_window_script, { args = {
    index = tonumber(opts.fargs[1]), sidebars = tonumber(opts.fargs[2]),
  } })
end, { nargs = "+" })
-- Keep all editor Space sequences in Neovim. A native single-Space binding
-- snapshots sidebar visibility, then forwards Space without reserving a chord.
for key in ("1234567890"):gmatch(".") do
  map("n", "<space>" .. key, function()
    code.eval_async(focus_window_script, { args = {
      index = tonumber(key) == 0 and 10 or tonumber(key),
      sidebars = vim.g.dotfiles_focus_sidebars or 0,
    } })
  end, { desc = "Focus visible region " .. key })
end
local file_tree_script = table.concat(vim.fn.readfile(root .. "/vscode/file-tree.js"), "\n")
map("n", "<space>ft", function()
  code.eval_async(file_tree_script, { args = { reveal = false } })
end, { desc = "Focus file tree or Source Control for a diff" })
map("n", "<space>fo", function()
  code.eval_async(file_tree_script, { args = { reveal = true } })
end, { desc = "Reveal file in file tree or Source Control for a diff" })
-- Quick Open's "%" prefix is Quick Search; prefill the word under the cursor.
map("n", ",G", function()
  code.action("workbench.action.quickOpen", { args = { "%" .. vim.fn.expand("<cword>") } })
end)
-- Full Search view for regex, include/exclude and long result lists.
map("n", "<space>ss", function()
  code.action("workbench.action.findInFiles")
end)
map("n", "<space>sS", function()
  code.action("workbench.action.findInFiles", { args = { query = vim.fn.expand("<cword>") } })
end)
map("n", "<space>sP", function()
  code.action("workbench.action.replaceInFiles", { args = { query = vim.fn.expand("<cword>") } })
end)
map("n", "<space>lf", function()
  -- Ruff's formatter leaves imports alone; sorting is a separate action (I001).
  if vim.bo.filetype == "python" then
    code.action("runCommands", { args = { commands = { "ruff.executeOrganizeImports", "editor.action.formatDocument" } } })
  else
    code.action("editor.action.formatDocument")
  end
end, { desc = "Format document; Python also organizes imports" })
map("x", "<space>lf", function()
  -- Prettier has no Markdown range formatter; keep this key useful in Visual mode.
  code.action(vim.bo.filetype == "markdown" and "editor.action.formatDocument" or "editor.action.formatSelection")
end, { desc = "Format Markdown document / selection in other languages" })
action("<space>lc", "editor.action.commentLine", { "n", "x" })
action("q", "workbench.action.closeGroup", "x")
action("<space>sp", "workbench.action.replaceInFiles", "x")
map("n", "<space>th", "<Cmd>nohlsearch<CR>")
dofile(root .. "/vscode/actions.lua")(code, action)
