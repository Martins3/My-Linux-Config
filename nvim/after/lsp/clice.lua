local roots = require("usr.lsp_roots")

-- 所有 C/C++ 项目都使用 clice，内核额外关闭 clang-tidy 和自动插入 #include
local kernel_options = {
  rules = { { lint = false } },
  -- 内核头文件需要手动选择，不要在补全时自动插入 #include
  code_completion = { insert_includes = false },
}

-- clice 的索引数据库不支持 NFS / Lustre / 9p 等远端文件系统，否则会拒绝服务。
-- 对位于远端文件系统且未在 clice.toml 显式设置 cache_dir 的项目，通过 LSP
-- initializationOptions 自动将 cache_dir（以及派生的 precompiled / logs / socket）
-- 重定向到本地 /tmp 下按用户和项目真实路径哈希隔离的目录。
local remote_fs_types = {
  ["9p"] = true,
  afs = true,
  beegfs = true,
  ceph = true,
  cifs = true,
  glusterfs = true,
  gpfs = true,
  lustre = true,
  nfs = true,
  nfs4 = true,
  panfs = true,
  smb3 = true,
  ["fuse.gvfsd-fuse"] = true,
  ["fuse.rclone"] = true,
  ["fuse.s3fs"] = true,
  ["fuse.sshfs"] = true,
}

local function is_remote_fs(path)
  local f = io.open("/proc/mounts", "r")
  if not f then
    return false
  end
  local real = vim.uv.fs_realpath(path) or path
  local best_len = -1
  local best_type = nil
  for line in f:lines() do
    local _, mnt, fstype = line:match("^(%S+)%s+(%S+)%s+(%S+)")
    if mnt and fstype then
      mnt = mnt:gsub("\\(%d%d%d)", function(oct)
        return string.char(tonumber(oct, 8))
      end)
      local matched = real == mnt
        or (mnt == "/" and vim.startswith(real, "/"))
        or vim.startswith(real, mnt .. "/")
      if matched and #mnt > best_len then
        best_len = #mnt
        best_type = fstype
      end
    end
  end
  f:close()
  return best_type ~= nil and remote_fs_types[best_type] == true
end

-- 尊重项目自己显式配置的 cache_dir（例如配合离线 `clice index` 使用的目录）
local function has_explicit_cache_dir(root)
  for _, rel in ipairs({ "clice.toml", ".clice/clice.toml" }) do
    local f = io.open(root .. "/" .. rel, "r")
    if f then
      for line in f:lines() do
        if line:match("^%s*cache_dir%s*=") then
          f:close()
          return true
        end
      end
      f:close()
    end
  end
  return false
end

local function local_cache_dir(root)
  local real = vim.uv.fs_realpath(root) or root
  local user = (vim.env.USER or "user"):gsub("[^%w._-]", "_")
  local name = vim.fs.basename(real):gsub("[^%w._-]", "_")
  local hash = vim.fn.sha256(real):sub(1, 12)
  local dir = string.format("/tmp/clice-cache-%s/%s-%s", user, name, hash)
  vim.fn.mkdir(dir, "p")
  return dir
end

return {
  root_dir = function(bufnr, on_dir)
    local root = roots.find_c_root(bufnr)
    if root then
      on_dir(root)
    end
  end,
  before_init = function(params, config)
    local opts = {}
    if roots.is_linux_kernel_root(config.root_dir) then
      opts = vim.deepcopy(kernel_options)
    end
    if config.root_dir and is_remote_fs(config.root_dir) and not has_explicit_cache_dir(config.root_dir) then
      opts.cache_dir = local_cache_dir(config.root_dir)
    end
    if next(opts) ~= nil then
      params.initializationOptions = vim.tbl_deep_extend("force", params.initializationOptions or {}, opts)
    end
  end,
}
