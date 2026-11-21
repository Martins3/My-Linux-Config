# 2026 年在 macOS 上用 clice 阅读 Linux 内核

在 [ccls 和 clangd 的对比](./ccls-vs-clangd.md) 之后，2026.11 clice 发布了第一个稳定版 v1.0.0。
本文记录在 macOS (Apple Silicon) 上用 VS Code + Podman dev container + clice 阅读、编译内核的搭建方法，
以及拿 [issues](https://github.com/Martins3/My-Linux-Config/issues) 中记录的 ccls / clangd 问题逐个验证 clice 的结果。

## 验证结果

### clice 中不存在的问题

| Issue | 问题 | clice 的结果 |
|---|---|---|
| [#187](https://github.com/Martins3/My-Linux-Config/issues/187) | 无法搜索到宏 `KVM_SET_CLOCK` | 可以搜索到，引用 `arch/x86/kvm/x86.c:4685` |
| [#179](https://github.com/Martins3/My-Linux-Config/issues/179) | `trace_array_printk` 找不到所有引用 | `trace_osnoise.c` 中的 2 处都找到，和 grep 一致 |
| [#118](https://github.com/Martins3/My-Linux-Config/issues/118) | enum 成员 `NR_FILE_PAGES`、`CPUID_7_ECX` 无法 reference | 19 处和 4 处，和 grep 完全一致 |
| [#118](https://github.com/Martins3/My-Linux-Config/issues/118) | `thread_union::task` 没有引用 | 0 处，grep 确认内核中确实没有使用 |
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

### 没有测试的

- [#95](https://github.com/Martins3/My-Linux-Config/issues/95) 高亮问题：只有截图，无法确定具体位置
- [#131](https://github.com/Martins3/My-Linux-Config/issues/131) [#40](https://github.com/Martins3/My-Linux-Config/issues/40)：已经确认是 telescope / coc 的问题
- [#189](https://github.com/Martins3/My-Linux-Config/issues/189) [#192](https://github.com/Martins3/My-Linux-Config/issues/192)：和内核无关

注意，以上结论是在 clice 上验证的，没有用当前版本的 clangd 在同一棵树上重新测试，
[ccls 和 clangd 的对比](./ccls-vs-clangd.md) 中 clangd 的问题主要是 clangd 13 - 16 时期记录的。
