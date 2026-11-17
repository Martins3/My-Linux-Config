# 2026 年在 macOS 上用 clice 阅读 Linux 内核

在 [ccls 和 clangd 的对比](./ccls-vs-clangd.md) 之后，2026.11 clice 发布了第一个稳定版 v1.0.0。
本文记录在 macOS (Apple Silicon) 上用 VS Code + Podman dev container + clice 阅读、编译内核的搭建方法，
以及拿 [issues](https://github.com/Martins3/My-Linux-Config/issues) 中记录的 ccls / clangd 问题逐个验证 clice 的结果。

测试版本：clice 1.0.0 (内置 clang 23)，内核 7.4-rc4 (666539eecdf4)，构建工具链 clang 20.1.8。

## 为什么源码不能放在 macOS 的文件系统上

macOS 的 APFS 默认大小写不敏感，而内核中有 13 组只有大小写不同的文件，例如：

```txt
include/uapi/linux/netfilter/xt_CONNMARK.h   <- target
include/uapi/linux/netfilter/xt_connmark.h   <- match
net/netfilter/xt_TCPMSS.c / xt_tcpmss.c
tools/memory-model/litmus-tests/Z6.0+pooncelock+poonceLock+pombonce.litmus
```

checkout 之后同一组文件只能落盘一个，`git status` 永远显示这些文件被修改，`git checkout .` 也无法恢复，编译也会出问题。
可以用下面的命令列出冲突：

```sh
git ls-files | sort -f | uniq -di
```

可选方案：

1. 新建大小写敏感的 APFS 卷：`diskutil apfs addVolume disk3 "Case-sensitive APFS" linux`。
   但是 Podman machine (libkrun) 默认只共享 `/Users`、`/private`、`/var/folders`，`/Volumes` 下的卷容器看不到。
2. 源码直接放在 Podman named volume 中 (虚拟机里的 ext4)：大小写敏感，编译和索引也比 virtiofs 快得多。
   缺点是 macOS 侧看不到源码，需要通过 `podman exec` 访问。

最后选择了方案 2。

## 搭建方法

配置在 [vscode/devcontainer/linux/.devcontainer](../vscode/devcontainer/linux/.devcontainer)：

- `Dockerfile`：Fedora 42 + 内核编译依赖 + clang/lld/llvm
- `devcontainer.json`：
  - `workspaceMount` 指向 named volume `linux-src`，`workspaceFolder` 为 `/workspaces/linux`
  - `containerEnv` 设置 `ARCH=x86_64`、`LLVM=1`，直接 `make` 即可。Apple Silicon 上用 LLVM 交叉编译 x86_64 不需要额外的交叉工具链；
    同时 compile_commands.json 中是 clang 的参数，避免 GCC 参数的问题
  - 安装 `clice-io.clice` 扩展，扩展中自带 clice server，镜像中不需要单独安装
  - 关闭 clang-tidy (`lint = false`) 和补全时自动插入头文件 (`insert_includes = false`)

VS Code 中 `dev.containers.dockerPath` 设置为 `/opt/podman/bin/podman`。

### 1. 创建 volume 并 clone

从本地已有仓库 clone，复用对象，不需要重新从 GitHub 下载：

```sh
mkdir -p ~/data/linux-dev
ln -s ~/.dotfiles/vscode/devcontainer/linux/.devcontainer ~/data/linux-dev/.devcontainer
cd ~/data/linux-dev/.devcontainer && podman build -t linux-dev .

podman volume create linux-src
podman run --rm -v linux-src:/workspaces -v /path/to/old/linux:/host:ro linux-dev sh -c '
  git clone /host /workspaces/linux &&
  git -C /workspaces/linux remote set-url origin https://github.com/torvalds/linux'
```

没有本地仓库的话，也可以直接用 VS Code 的 "Dev Containers: Clone Repository in Container Volume"。

### 2. 编译并生成 compile_commands.json

```sh
podman run --rm -v linux-src:/workspaces -w /workspaces/linux -e ARCH=x86_64 -e LLVM=1 linux-dev sh -c '
  make defconfig &&
  scripts/config -e KVM -e KVM_INTEL -e KVM_AMD -e MEMCG -e TRANSPARENT_HUGEPAGE -e HUGETLBFS \
                 -e FTRACE -e FUNCTION_TRACER -e OSNOISE_TRACER -e TIMERLAT_TRACER -e KSM -e PCI_IOV &&
  make olddefconfig && make -j$(nproc) && make compile_commands.json'
```

x86_64 defconfig 不包含 KVM、memcg、THP 等，没有编译的文件是无法被索引的，所以额外打开了这些选项。
在 5 核 8G 的 Podman machine 中 defconfig 编译大约 8 分钟，打开上述选项后有 3046 个编译单元。

### 3. 提前建立索引

扩展本身也会在后台建立索引，但是可以提前用 CLI 建好，打开 VS Code 就可以直接使用。
CLI 从 [releases](https://github.com/clice-io/clice/releases) 下载 `aarch64-unknown-linux-gnu.tar.gz`，解压后挂载到容器中：

```sh
podman run --rm -v linux-src:/workspaces -w /workspaces/linux -v $PWD/clice:/opt/clice:ro linux-dev \
  /opt/clice/bin/clice index --jobs 5
```

- 注意是 `--jobs 5`，`-j5` 会报 unknown option
- 3000 个编译单元大约 7.5 分钟，索引在 `.clice/` 中，约 500M，clice 会自动生成 `.gitignore`
- CLI 和扩展的版本需要一致 (都是 1.0.0)，Marketplace 上 1.1.x 是 pre-release 版本，不要切换，否则可能重新索引
- clice 23 比编译用的 clang 20 多一些 warning，例如 `default initialization of an object of type 'const unsigned long' leaves the object uninitialized`，可以忽略
- 不要 kill -9 `clice serve`，否则 `.clice/server.json` 和 `server.sock` 残留，后续 `clice index` 会认为 server 还在运行，什么都不做；删掉这两个文件即可

### 4. 使用

VS Code 打开 `~/data/linux-dev`，执行 "Reopen in Container"。修改配置后：

```sh
make menuconfig && make -j$(nproc) && make compile_commands.json
```

clice 默认每 30 秒检查一次 compile_commands.json，会在后台增量索引。

切换架构需要修改 `containerEnv` 中的 `ARCH`，然后 `make mrproper`。

## 用 clice CLI 验证

clice 的 CLI 可以直接查询持久化的索引，非常适合和 grep 对比：

```sh
clice query symbol-search KVM_SET_CLOCK
clice query references NR_FILE_PAGES
clice query references include/linux/memcontrol.h:205:23   # file:line:column
clice query definition mm/slub.c:3597:22
clice query references slab::callback_head                 # 用限定名查询
clice inspect hover mm/slub.c --markers markers.json       # markers 是字节偏移
```

验证方法：clice 的引用结果和 grep 在 "实际编译了的文件" 中的结果逐行对比 (`.c` 文件存在对应的 `.o` 才算)。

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
