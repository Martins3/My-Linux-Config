## .h 默认启用的是 cpp ，但是 cpp 中没有 once

- https://github.com/rafamadriz/friendly-snippets/blob/main/snippets/c/c.json
- https://www.reddit.com/r/neovim/comments/13yw98e/how_can_i_switch_the_local_input_method_in_vim_on/

## [ ] 此外，struct-> 补全的时候，会出现在第一个字母上

- 是 ccls 的问题吗?

## lua 的格式化总是修改大片的代码

## nvim-cmp 补全时报 Invalid 'start_row': out of range

2026-09-29，在 Neovim 0.12.3 / nvim-cmp `2ffe79f1` 上复现：

1. 在文件最后一行输入文字，等待补全菜单出现。
2. 用 `<C-u>` 删除已输入文字，再用退格与上一行合并。
3. 候选菜单仍然显示，按回车确认时，`core.lua:403` 报错，且可能重复插入文字。

[上游 #2219](https://github.com/hrsh7th/nvim-cmp/pull/2219)
限制了 `TextChangedI` / `TextChangedP` 的处理，删除或合并行后候选未正确失效，
确认时仍使用旧行号。仅加载 nvim-cmp 也能复现，与保存或其他补全源无关。

目前在 `nvim/lua/usr/lazy.lua` 和 `nvim/lazy-lock.json` 中固定到前一个提交
`7d850f3daf38462c4760adae9cfdbd3417bbc01c`。相同步骤下菜单正确关闭，回车正常换行。
待上游修复并通过上述步骤验证后，再移除版本固定。

## typist 在 windows 下无法正常使用

https://github.com/Myriad-Dreamin/tinymist/commit/60561572fb95c22ebf6f4a737dd9011a3f02d1c2
标题是 fix: adapt path model for typst 0.15 (#2561)。

这个提交在 crates/tinymist-world/src/entry.rs 中做了这处修改：

```diff
- entry.map(VirtualPath::new),
+ entry.map(|entry| {
+     VirtualPath::new(entry.to_string_lossy())
+         .expect("entry path must be a valid virtual path")
+ }),
```

它把系统路径转成字符串，交给新版虚拟路径接口，却没有转换 Windows 的反斜杠。接口返回 Backslash，
随后 expect() 触发崩溃，和本机实测完全对应。

当前的 workaround 解决办法是，添加       get_main_file = vim.fs.normalize 来解决

## markdown 被外部修改后反复 reload，nvim 内存涨到 1 GB

发现经过：Mac 内存紧张，查到一个只开了 18 小时、工作目录在 `~/data/day0-auto` 的 nvim
占了 996 MB（几乎全被压缩）。`vmmap -summary` 显示约 673 MB 在 `VM_ALLOCATE`（LuaJIT 的堆），
约 318 MB 在 `MALLOC_SMALL`。session 里只有几个小 markdown，不是大文件；
Telescope、nvim-tree、终端 buffer（scrollback 有上限）实测都不涨。
day0-auto 的特点是 agent 一直在改写 `steps/*.md`，而这些文件正开在 nvim 里，
于是用 headless nvim + `--remote-expr 'execute("checktime")'` 模拟外部改写后 reload。

复现（Neovim 0.12.4，1500 行、142 KB 的 markdown，外部追加一行再 `:checktime`，重复 200 次）：

| 条件 | reload 200 次后 footprint |
|---|---|
| `nvim --clean`，markdown | 10 MB -> 680 MB |
| `nvim --clean`，同一文件关掉 treesitter | -> 48 MB |
| `nvim --clean`，`eventignore=FileType` | -> 61 MB |
| 完整配置（修复前） | -> 595-658 MB |
| 完整配置 + 下面的 workaround | -> 91 MB |

`collectgarbage("collect")` 回收不了，`:bwipe` 后才释放，`undoreload=0` 无效，syntax 无关。
Python 文件即使开着 treesitter 也不涨。

原因：reload 会重跑 FileType。自带 `ftplugin/markdown.lua` 通过 `b:undo_ftplugin`
先 `vim.treesitter.stop()` 再 `vim.treesitter.start()`。`TSHighlighter.new()` 用
`register_cbs()` 往按 buffer 缓存的 parser 上挂回调，但 0.12.4 的 `TSHighlighter:destroy()`
不摘掉这些回调，于是每次 reload 都留下一个仍被 parser 引用的旧 highlighter。
markdown 有上千个 markdown_inline 注入子树，每个旧 highlighter 拽着几 MB 的 C 侧 treesitter 结构，
所以看起来是 C 内存涨、Lua 堆不怎么涨；Python 只有一棵树，代价可以忽略。
`nvim/lua/usr/nvim-treesitter.lua` 的 FileType autocmd 对 markdown 再 `start()` 一次，泄漏速度翻倍。

[上游 #43012](https://github.com/neovim/neovim/pull/43012)
（fix(treesitter): parser callbacks outlive highlighter/fold state）修复了这个问题，
release-0.12 分支未回合，已随 **Neovim 0.13.0** 正式发布。

当前的 workaround：

- `nvim/lua/usr/ts_highlighter_leak.lua`：包装 `TSHighlighter.new()`，记下它新挂到 parser 上的回调，
  在 `destroy()` 时从 parser 及所有子树上摘掉；对已有 highlighter 的 buffer 再次 `start()` 时先 destroy 旧的。
  在 `nvim/lua/usr/init.lua` 中紧跟 `usr.options` 加载，`nvim-0.13` 及以上自动跳过。
- `nvim/lua/usr/nvim-treesitter.lua` 的 FileType pattern 去掉 `markdown`，交给自带 ftplugin 启动。

已在 Neovim 0.13.0 上验证连续 reload 不再残留回调；待所有机器都升级到 0.13+ 后，可删除 `ts_highlighter_leak.lua` 和它的 require。

## Neovim 0.13 升级适配记录

- **内置 `diff` parser 与旧版 `nvim-treesitter` 冲突**：Neovim 0.13 内置了 `diff` parser 和 `runtime/queries/diff/highlights.scm`（包含 `(change) @diff.delta`）。
  此前为兼容 0.11 将 `nvim-treesitter` 锁在 `f8bbc3177d92` 并安装了旧版 `site/parser/diff.so`，升级 0.13 后会覆盖内置 parser 导致 query 报错，且旧 commit 的 health 检查误报 `is not in runtimepath`。
  解决：在 `nvim/lua/usr/lazy.lua` 中改为跟踪 `nvim-treesitter` `main` 分支（要求 Neovim >= 0.12），并在 `nvim/lua/usr/nvim-treesitter.lua` 中仅对 `< 0.13` 安装 `diff`；升级后删除残留的 `~/.local/share/nvim/site/parser/diff.so` 并更新 parser。
- **诊断跳转 API 弃用警告**：`vim.diagnostic.goto_next()` / `goto_prev()` 在 0.13 每次调用都会输出弃用警告，已在 `nvim/lua/usr/which-key.lua` 中迁移为 `vim.diagnostic.jump({ count = 1 })` / `vim.diagnostic.jump({ count = -1 })`。
- **其余清理**：`vim.loop.fs_stat` 改为 `vim.uv.fs_stat`；`nvim/lsp/efm.lua` 的 `command` 修正为 `cmd`；`nvim/lua/usr/version.lua` 下限更新为 `0.12.0`。
