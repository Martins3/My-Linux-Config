# 2026 年 clice

我注意到了这个文章
https://news.ycombinator.com/item?id=50508715
读完之后，我感觉是是很尝试一下了，效果非常好，
已经不用考虑 ccls 和 clangd 了。

在 [ccls 和 clangd 的对比](./ccls-vs-clangd.md) 之后，2026.11 clice 发布了第一个稳定版 v1.0.0。
本文记录在 macOS (Apple Silicon) 上用 VS Code + Podman dev container + clice 阅读、编译内核的搭建方法，

## 验证结果

### clice 中不存在的问题

| Issue | 问题 | clice 的结果 |
|---|---|---|
| [#187](https://github.com/Martins3/My-Linux-Config/issues/187) | 无法搜索到宏 `KVM_SET_CLOCK` | 可以搜索到，引用 `arch/x86/kvm/x86.c:4685` |
| [#179](https://github.com/Martins3/My-Linux-Config/issues/179) | `trace_array_printk` 找不到所有引用 | `trace_osnoise.c` 中的 2 处都找到，和 grep 一致 |
| [#118](https://github.com/Martins3/My-Linux-Config/issues/118) | enum 成员 `NR_FILE_PAGES`、`CPUID_7_ECX` 无法 reference | 19 处和 4 处，和 grep 完全一致 |
| [#118](https://github.com/Martins3/My-Linux-Config/issues/118) | `thread_union::task` 没有引用 | 0 处，grep 确认所有架构中都没有访问 `.task` 成员，`thread_union` 只被当作 `init_thread_union` 的栈地址（汇编、`sizeof`、`.stack`）使用；`thread_union::thread_info` 在 arm64 等选择了 `CONFIG_THREAD_INFO_IN_TASK` 的架构中被 `#ifndef` 去掉，所以不存在 |
| [#110](https://github.com/Martins3/My-Linux-Config/issues/110) | 数组 designated initializer 中的 enum 找不到 | `NULL_COMPOUND_DTOR` 已经被删除，用同样写法的 `[I(NR_FILE_PAGES)] = "nr_file_pages"` 验证，可以找到 |
| [#93](https://github.com/Martins3/My-Linux-Config/issues/93) | 匿名 union 成员 `memcg->memsw` | 10 处，和 grep 的差异全部在 `#ifdef CONFIG_MEMCG_V1` 中 |
| [#93](https://github.com/Martins3/My-Linux-Config/issues/93) | `task_mem` 中 `mm->total_vm` 等跳转 | 正确跳转到 `mm_types.h` |
| [#91](https://github.com/Martins3/My-Linux-Config/issues/91) | 搜索不到 `__populate_section_memmap` | 只返回实际编译的 `sparse-vmemmap.c` 中的定义，调用位置正确 |
| [#73](https://github.com/Martins3/My-Linux-Config/issues/73) | `kernel/sched/build_policy.c` 直接 include `idle.c` | `idle.c` 中 `do_idle` 的定义、引用，以及其他文件对 `cpu_startup_entry` 的调用都正确 |
| [#138](https://github.com/Martins3/My-Linux-Config/issues/138) | 头文件中函数的引用 | `mod_objcg_state` 已经被删除，用 `page_counter_read`、`folio_memcg` 验证，差异全部在 `CONFIG_MEMCG_V1`、`CONFIG_LRU_GEN` 中 |
| [#90](https://github.com/Martins3/My-Linux-Config/issues/90) [#92](https://github.com/Martins3/My-Linux-Config/issues/92) | ARM64 上 GCC 生成的 compile_commands.json (`-mabi=lp64` 等) | 用 GCC 15 编译 arm64 生成 compile_commands.json，44 个单元 0 失败 0 诊断，不需要删除 `-mabi=lp64` |
| [#89](https://github.com/Martins3/My-Linux-Config/issues/89) | ARM 上默认的索引并行度 | 默认是物理核数的一半，和平台无关，在 `[workers]` 中配置 |
| [#188](https://github.com/Martins3/My-Linux-Config/issues/188) | 无法格式化选中的代码 | 声明支持 `documentRangeFormatting`，没有实际测试 |
| [#109](https://github.com/Martins3/My-Linux-Config/issues/109) | 自动添加头文件 | clice 默认打开 (`code_completion.insert_includes`)，已经在配置中关闭 |

### 仍然存在的问题：根源是宏

这两个问题 ccls 和 clangd 也都存在，原因是字段名本身被宏替换了：

- [#191](https://github.com/Martins3/My-Linux-Config/issues/191) `rcu_head` 的 reference 会找到所有结构体中的 `rcu_head`

  `include/linux/types.h:258` 中有：

  ```c
  #define rcu_head callback_head
  ```

  所以 `struct rcu_head rcu_head;` 中的字段名预处理之后是 `callback_head`，光标在 `rcu_head` 上时解析为宏，引用有 812 处。
  clice 的索引中其实记录了真正的字段，`clice query references slab::callback_head` 可以准确得到 2 处使用，但是在编辑器中点击依然是宏。

- [#184](https://github.com/Martins3/My-Linux-Config/issues/184) `get_user` 被错误识别

  arm64 中 `#define get_user __get_user` 是 object-like 宏，`.get_user = get_pmreg` 在预处理之后确实变成了 `.__get_user`，
  `r->get_user` 同理，所以 hover 和跳转都是宏。

## nvim 中高亮错乱：是 nvim 0.12 的 bug

clice 的高亮通过 LSP semantic tokens 提供（支持 full / delta / range 三种请求），
nvim 用 priority 125 画在 treesitter (100) 之上。

在 nvim 0.12.4 中打开 `mm/vmscan.c` 这种大文件，等 clice 的 PCH / 索引完成之后，高亮会整体错位。
直接给 clice 发 `textDocument/semanticTokens/full`，返回的结果是正确的，文件没有修改时 delta 请求返回 0 个 edit；
但是 nvim 中保存的 token 开头是 `[619,0,3,0,0]`，这其实是 range 请求返回的数据。

原因是 nvim 0.12 的 `semantic_tokens.lua` 中，`mark_dirty` 重置了 `has_full_result`，但是保留了 `result_id`，
所以 refresh 的时候会同时发出 range 和 delta 两个请求。如果 range 的响应先到，`current_result.tokens` 被替换成 range 的数据，
之后 delta 的 edit 又被应用到这份数据上，token 就全乱了。
这个和时序有关，小文件上很难复现。

上游的修复是 [neovim#42356](https://github.com/neovim/neovim/pull/42356)（`fix(lsp): semantic token request/response races`），
只合入了 master，没有 backport 到 release-0.12，v0.12.6 中依然存在。

解决方法是使用 nightly，在 `nixpkgs/home/tools.nix` 中通过 [neovim-nightly-overlay](https://github.com/nix-community/neovim-nightly-overlay) 安装：

```nix
neovim-nightly = (builtins.getFlake "github:nix-community/neovim-nightly-overlay").packages.${pkgs.stdenv.hostPlatform.system}.default;
# ...
(wrapNeovim neovim-nightly { })
```

如果不想用 nightly，也可以在 `on_init` 中关闭 delta 请求绕过：

```lua
on_init = function(client)
  client.server_capabilities.semanticTokensProvider.full = true
end,
```

另外，clice 的 token type 中有一些不是 LSP 标准中的（`primitive`、`plain`、`field`、`directive`、`header`、`typeAlias`），
colorscheme 没有为这些类型定义高亮组，这部分显示的依然是 treesitter 的颜色。
