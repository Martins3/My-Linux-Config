-- Add the same capabilities to ALL server configurations.
-- Refer to :h vim.lsp.config() for more information.
vim.lsp.config("*", {
  capabilities = vim.lsp.protocol.make_client_capabilities()
})

local servers = {
  "bashls",
  "cssls",
  "efm",
  "html",
  "jsonls",
  "lua_ls",
  -- "marksman", 不够稳定，而且 CPU 消耗高
  "ruff",
  "ty",
  "vimls",
  "yamlls",
  "perlnavigator",
  "tinymist",
  -- "typos_lsp",
  -- "tsserver",
}

require("mason").setup()
require("mason-lspconfig").setup {
  ensure_installed = servers,
  automatic_enable = servers,
}
-- lsp 很容易到达 1G ，只看关键的，需要用的时候再打开
-- 但是这个日志过期了
-- vim.lsp.set_log_level(vim.log.levels.ERROR)

-- ccls 不能支持
-- clangd 在 aarch64 安装有问题
-- 所有 C/C++ 项目优先使用 clice ，没有安装时内核回退到 ccls ，其他项目回退到 clangd
local c_servers = vim.fn.executable('clice') == 1 and { 'clice' } or { 'ccls', 'clangd' }
for _, server in ipairs(vim.list_extend(c_servers, { 'nixd' })) do
  if vim.fn.executable(server) == 1 then
    vim.lsp.enable(server)
  end
end
-- 虽然打开这个会让
-- 打开这个选项会让 telescope ui 不正常
-- vim.o.winborder = 'rounded'

vim.diagnostic.config({
  virtual_text = false, -- 关闭右侧文字，只保留悬浮窗
  signs = true,         -- 左侧图标保留
  float = { border = 'rounded' },
})

-- 光标停留时自动显示诊断
vim.api.nvim_create_autocmd('CursorHold', {
  -- focusable 就是光标是否可以选中报错的框
  callback = function() vim.diagnostic.open_float(nil, { focusable = false }) end,
})

local map = vim.keymap.set
map({ "n", "x" }, "<space>lf", function()
  require("conform").format { lsp_fallback = true }
end, { desc = "general format file" })

-- C/C++/CUDA 保存时自动格式化，和 VS Code 的 formatOnSaveMode = modificationsIfAvailable 一致:
-- 只在工程有 .clang-format 时生效；git 管理的文件只格式化改动的 hunk，避免把整个文件
-- (例如内核里本来就不符合 .clang-format 的代码) 全部改掉；不在 git 中的文件格式化整个文件。
-- 临时关闭: :let g:disable_autoformat = 1 或 :let b:disable_autoformat = 1
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = { "*.c", "*.h", "*.cc", "*.cpp", "*.cxx", "*.hh", "*.hpp", "*.hxx", "*.cu", "*.cuh" },
  callback = function(args)
    local buf = args.buf
    if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then
      return
    end
    local name = vim.api.nvim_buf_get_name(buf)
    if not vim.fs.find({ ".clang-format", "_clang-format" }, { path = vim.fs.dirname(name), upward = true })[1] then
      return
    end
    local conform = require("conform")
    local ok, hunks = pcall(require("gitsigns").get_hunks, buf)
    if not ok or hunks == nil then
      conform.format({ bufnr = buf, timeout_ms = 2000 })
      return
    end
    -- 从下往上格式化，前面 hunk 的行号不会被后面的修改影响
    for i = #hunks, 1, -1 do
      local hunk = hunks[i]
      if hunk.type ~= "delete" and hunk.added.count > 0 then
        local first = hunk.added.start
        local last = first + hunk.added.count - 1
        local last_line = vim.api.nvim_buf_get_lines(buf, last - 1, last, true)[1]
        conform.format({
          bufnr = buf,
          timeout_ms = 2000,
          range = { start = { first, 0 }, ["end"] = { last, #last_line } },
        })
      end
    end
  end,
})
