local roots = require("usr.lsp_roots")

-- 所有 C/C++ 项目都使用 clice，内核额外关闭 clang-tidy 和自动插入 #include
local kernel_options = {
  rules = { { lint = false } },
  -- 内核头文件需要手动选择，不要在补全时自动插入 #include
  code_completion = { insert_includes = false },
}

return {
  root_dir = function(bufnr, on_dir)
    local root = roots.find_c_root(bufnr)
    if root then
      on_dir(root)
    end
  end,
  before_init = function(params, config)
    if roots.is_linux_kernel_root(config.root_dir) then
      params.initializationOptions = kernel_options
    end
  end,
}
