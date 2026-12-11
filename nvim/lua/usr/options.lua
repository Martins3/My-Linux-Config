local options = {
  backup = false, -- creates a backup file
  completeopt = { "menuone", "noselect" }, -- mostly just for cmp
  conceallevel = 0, -- so that `` is visible in markdown files
  fileencoding = "utf-8", -- the encoding written to a file
  hlsearch = true, -- highlight all matches on previous search pattern
  pumheight = 10, -- pop up menu height
  showmode = false, -- we don't need to see things like -- INSERT -- anymore
  smartcase = true, -- smart case
  splitbelow = true, -- force all horizontal splits to go below current window
  splitright = true, -- force all vertical splits to go to the right of current window
  swapfile = false, -- creates a swapfile
  termguicolors = true, -- set term gui colors (most terminals support this)
  timeoutlen = 300, -- time to wait for a mapped sequence to complete (in milliseconds)
  undofile = true, -- enable persistent undo
  updatetime = 300, -- faster completion (4000ms default)
  writebackup = false, -- if a file is being edited by another program (or was written to file while editing with another program), it is not allowed to be edited
  cursorline = true, -- highlight the current line
  number = true, -- set numbered lines

  signcolumn = "yes", -- always show the sign column, otherwise it would shift the text each time
  linebreak = true, -- companion to wrap, don't split words
  whichwrap = "bs<>[]hl", -- which "horizontal" keys are allowed to travel to prev/next line

  -- 我设置的部分
  wrap = false, -- 不要自动 wrap
  laststatus = 3, -- 只有一个全局的 status line，而不是每一个 window 一个
}

for k, v in pairs(options) do
  vim.opt[k] = v
end

if vim.fn.has("win32") == 1 then
  vim.opt.shell = "nu"
  vim.opt.shellcmdflag = "--stdin -c"
  vim.opt.shellredir = "out+err> %s"
  vim.opt.shellpipe = "out+err> %s"
  vim.opt.shellquote = ""
  vim.opt.shellxquote = ""
else
  -- remote-ssh（:connect ssh://...）和部分 GUI 入口通过非登录 shell 启动 nvim，
  -- 不会加载 .zshrc 等配置，导致 PATH 缺少用户自装工具和按架构隔离的集群工具目录
  -- （如 clice、zsh、rg、fd、tree-sitter 等）。usr.options 最先加载，提前把存在的目录
  -- 补进 PATH，确保后续 mason / lsp / telescope / treesitter 都能正常命中。
  local arch = vim.uv.os_uname().machine
  local path = vim.env.PATH or ""
  local existing = {}
  for _, dir in ipairs(vim.split(path, ":", { plain = true })) do
    existing[dir] = true
  end
  local candidates = {
    "go/bin",
    ".local/bin",
    ".cargo/bin",
    ".npm-packages/bin",
    ".local." .. arch .. "/bin",
    ".cpkg." .. arch .. "/bin",
    ".pixi." .. arch .. "/bin",
    ".uv." .. arch .. "/bin",
    ".npm." .. arch .. "/bin",
  }
  local extra = {}
  for _, rel in ipairs(candidates) do
    local dir = vim.fn.expand("~/" .. rel)
    if not existing[dir] and vim.uv.fs_stat(dir) then
      table.insert(extra, dir)
    end
  end
  if #extra > 0 then
    vim.env.PATH = table.concat(extra, ":") .. (path ~= "" and (":" .. path) or "")
  end
  -- 部分集群默认登录 shell 是 csh/tcsh，在非登录启动下会被继承给 vim.o.shell，
  -- 导致 :! / toggleterm / code_runner 里的 POSIX 语法报错；有 zsh/bash 时自动切过去。
  if vim.o.shell:match("csh$") then
    for _, sh in ipairs({ "zsh", "bash" }) do
      local resolved = vim.fn.exepath(sh)
      if resolved ~= "" then
        vim.o.shell = resolved
        break
      end
    end
  end
end

-- vim.opt.shortmess = "ilmnrx"                        -- flags to shorten vim messages, see :help 'shortmess'
vim.opt.shortmess:append("c") -- don't give |ins-completion-menu| messages
vim.opt.iskeyword:append("-") -- hyphenated words recognized by searches
vim.opt.formatoptions:remove({ "c", "r", "o" }) -- don't insert the current comment leader automatically for auto-wrapping comments using 'textwidth', hitting <Enter> in insert mode, or hitting 'o' or 'O' in normal mode.
vim.opt.runtimepath:remove("/usr/share/vim/vimfiles") -- separate vim plugins from neovim in case vim still in use
