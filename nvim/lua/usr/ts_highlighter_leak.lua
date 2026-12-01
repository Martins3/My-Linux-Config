-- Neovim 0.12.x: TSHighlighter:destroy() does not unregister the callbacks
-- that TSHighlighter.new() put on the per-buffer cached parser. The markdown
-- ftplugin does treesitter.stop() + start() on every FileType event, so every
-- reload of a markdown buffer (autoread / :checktime / :e) leaves a zombie
-- highlighter attached, and the buffer grows by MBs per reload.
-- Upstream fix: neovim/neovim#43012 (master, not in 0.12.4). Drop this file
-- once the installed nvim contains it.
if vim.fn.has("nvim-0.13") == 1 then
  return
end

local ok, TSHighlighter = pcall(require, "vim.treesitter.highlighter")
if not ok or TSHighlighter._leak_shim then
  return
end
TSHighlighter._leak_shim = true

local function snapshot(t)
  local s = {}
  for name, list in pairs(t or {}) do
    s[name] = {}
    for _, f in ipairs(list) do
      s[name][f] = true
    end
  end
  return s
end

local function added(t, before)
  local out = {}
  for name, list in pairs(t or {}) do
    for _, f in ipairs(list) do
      if not (before[name] and before[name][f]) then
        out[f] = true
      end
    end
  end
  return out
end

local function strip(ltree, fns)
  for _, field in ipairs({ "_callbacks", "_callbacks_rec" }) do
    for _, list in pairs(ltree[field] or {}) do
      for i = #list, 1, -1 do
        if fns[list[i]] then
          table.remove(list, i)
        end
      end
    end
  end
  for _, child in pairs(ltree._children or {}) do
    strip(child, fns)
  end
end

local orig_new = TSHighlighter.new
TSHighlighter.new = function(tree, opts)
  -- start() on a buffer that is already highlighted replaces the active
  -- highlighter without destroying it; destroy it so its callbacks go too.
  local buf = tree:source()
  local old = type(buf) == "number" and TSHighlighter.active[buf]
  if old then
    old:destroy()
  end
  local b1, b2 = snapshot(tree._callbacks), snapshot(tree._callbacks_rec)
  local self = orig_new(tree, opts)
  local fns = added(tree._callbacks, b1)
  for f in pairs(added(tree._callbacks_rec, b2)) do
    fns[f] = true
  end
  rawset(self, "_leak_shim_cbs", fns)
  return self
end

local orig_destroy = TSHighlighter.destroy
TSHighlighter.destroy = function(self, ...)
  local fns = rawget(self, "_leak_shim_cbs")
  if fns and self.tree then
    pcall(strip, self.tree, fns)
    rawset(self, "_leak_shim_cbs", nil)
  end
  return orig_destroy(self, ...)
end
