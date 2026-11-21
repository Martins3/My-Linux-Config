local roots = require("usr.lsp_roots")

-- 只用于内核，其他 C/C++ 项目继续使用 clangd
return {
  root_dir = function(bufnr, on_dir)
    local root = roots.find_c_root(bufnr)
    if roots.is_linux_kernel_root(root) then
      on_dir(root)
    end
  end,
  init_options = {
    rules = { { lint = false } },
    -- 内核头文件需要手动选择，不要在补全时自动插入 #include
    code_completion = { insert_includes = false },
  },
}
