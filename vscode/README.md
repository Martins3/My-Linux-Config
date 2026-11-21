# VS Code 中的 Neovim

配置源在本目录；终端 Neovim 的入口和插件配置保持原样。VS Code 使用独立 `init.lua`，加载 Leap、nvim-surround 和 translator.nvim（普通模式空格 `at` 用 dict.cn 查光标下单词，结果以通知显示，与终端 Neovim 一致），并复用 `nvim/lua/usr/ft.lua`。

提示音默认静音：`accessibility.signalOptions.volume=0` 静音 VS Code 的错误、警告、保存等 Accessibility Signals，`accessibility.signals.terminalBell.sound=off` 关闭集成终端响铃；独立 Neovim 入口设置 `belloff=all`，关闭无效操作或搜索失败等 Vim 响铃。修改后执行 **Developer: Reload Window**。

## 安装与更新

在仓库根目录运行 `python3 vscode/install.py`（macOS、Linux、Windows 通用，Windows 用 Scoop 的 `python`），然后在 VS Code 命令面板执行 **Developer: Reload Window**。前提是 `code` 和 `nvim` 在 PATH 中，仓库位于 `~/.dotfiles`。

`settings.json` 不含机器专属路径，同一文件直接用于三个平台：`nvim` 从 PATH 查找；入口统一写 `~/.dotfiles/vscode/init.lua`，由 Neovim 的 `-u` 展开 `~`（Windows 展开为 `%USERPROFILE%`）；Dev Containers 用 PATH 中的 `podman`。Windows 开启开发者模式时可建软链接，否则安装器改为复制，修改仓库后需重新运行。

macOS 上安装器会为 VS Code 设置 `ApplePressAndHoldEnabled=false`，让按住 `h/j/k/l` 连续移动。首次应用此项需要用 **Cmd-Q 完整退出 VS Code 后重新打开**，仅 Reload Window 不够；此设置只作用于 VS Code，不改变其他应用的长按行为。

安装器备份用户配置、本目录配置和扩展版本，合并设置、快捷键及 Tasks 到仓库源文件（带注释的 `settings.json` 不回写，用户独有项只留在备份中）；随后将用户目录的 `settings.json`、`keybindings.json`、`tasks.json` 软链接到本目录同名文件。通过 VS Code CLI 安装 VSCode Neovim、Catppuccin、Remote-SSH、CMake Tools、GitLens、Codex、Python、Pylance、Ruff 和 Tinymist，使用市场默认版本及正常更新机制，再卸载存在冲突的 VSCodeVim。安装器还会删除 Bookmarks 扩展 `package.json` 中书签栏的行内按钮（编辑标签/删除，仍保留在右键菜单），并清除 VS Code 的扩展清单缓存；扩展更新会恢复这些按钮，需重新运行安装器并 Reload Window。Lua 插件放在 Neovim 数据目录的 `vscode-plugins/`，与终端插件独立；首次从 `plugins.json` 中的上游地址克隆，不固定提交。已有插件需要更新时，在各自目录运行 `git pull --ff-only`。

链接建立后，编辑本目录的设置、快捷键或 Tasks 即可由 VS Code 自动读取，无需再次运行安装器；在 VS Code 设置界面中的修改也会写入仓库。Lua/JS 修改仍需重载窗口。新机器或恢复断开的链接时再运行安装器。安装器可读取带注释的 JSONC。首次链接保留用户独有设置，冲突项以仓库为准；快捷键按相同按键/条件合并，Tasks 按 label 合并，保留用户自建任务及 inputs。

个人项目默认信任：用户设置 `security.workspace.trust.enabled=false` 关闭 Workspace Trust，本地和 Remote SSH 打开项目都无需逐个确认。修改后执行 **Developer: Reload Window**；新机器安装本目录配置后沿用。此设置对所有打开的项目生效，陌生仓库也不会进入 Restricted Mode；如需恢复检查，将其改为 `true`。参见 [Workspace Trust 官方说明](https://code.visualstudio.com/docs/editing/workspaces/workspace-trust#can-i-disable-the-workspace-trust-feature)。

安装器会加载与终端 Neovim 相同的 [friendly-snippets](https://github.com/rafamadriz/friendly-snippets) 通用片段库，并从 `nvim/snippets/` 的 C、C++、Markdown 文件转换 18 个自定义片段，生成原生 VS Code snippets。通用库独立克隆到 Neovim 数据目录的 `vscode-plugins/friendly-snippets/`，已有库可在该目录运行 `git pull --ff-only` 更新。用户目录的 `snippets/dotfiles.code-snippets` 链接到 `vscode/generated/snippets.code-snippets`；生成目录不提交到 Git。自定义片段请编辑原 SnipMate 文件，然后重新运行安装器并重载窗口。

插入模式输入 `for`、`if`、Python 的 `def`，或自定义 `import/qpr` 等触发词，从补全列表选中片段按 Enter 展开；没有弹出列表时，可通过命令面板 **Insert Snippet** 选择。Tab 支持片段补全及占位符前进，Shift-Tab 后退，补全列表可见时沿用既有候选切换习惯。片段候选置顶；C++ 通用及自定义片段同时覆盖 `cpp` 和 CUDA 的 `cuda-cpp`，适用于 `.cpp/.cu/.cuh`。本机用户 snippets 可用于 Remote SSH 窗口，无需复制到各远端项目。

Markdown 已开启正文自动补全提示：输入 `date`，选中同名片段按 Enter，展开为当天的 `YYYY-MM-DD`（日期在展开时计算）。该片段来自共用 friendly-snippets；`qpr` 来自自定义片段，在 C 中展开为带位置标记的 `printf`，在 C++/CUDA 中展开为 `std::cout`。补全列表可见时 Tab 仍用于切换候选，Enter 确认展开。

首轮安装前的备份是：

`~/Library/Application Support/Code/User/dotfiles-backup-20261030-152939-437641/`

## Codex 与本机代理

`chatgpt.commentCodeLensEnabled=false` 关闭 TODO 注释上方的 **Implement with Codex** 提示。

Mac 本机需要安装主扩展 `openai.chatgpt`；`openai.codex-audio` 只提供麦克风支持，不能代替主扩展。隐藏 Activity Bar 后，可用命令面板的 **Codex: Open Codex Sidebar** 打开。

在编辑器可视模式选中代码后，依次按 **`,a`** 执行 `chatgpt.addToThread`，把选区加入 VS Code 的 Codex 插件聊天，然后输入问题；仅保留这一项 Codex 自定义快捷键。编辑器内逗号前缀由 Neovim 处理，避免 VS Code 的组合键拦截 `,y` 等剪贴板映射；修改后需重载窗口。普通模式的 `,a` 仍整理 backtrace。

Mac 上的 Codex 需要公司代理 `http://10.6.12.95:3128`，但它只属于这台机器的网络，不写入共享的 `http.proxy`。VS Code 从 Dock/Spotlight 启动时会用登录 shell 解析环境，并设置 `VSCODE_RESOLVING_ENVIRONMENT=1`；`~/data/nv/env/zsh` 只在 macOS 的这一步导出 `HTTP_PROXY`、`HTTPS_PROXY`，扩展进程继承后传给 Codex 后台。集成终端通过 `terminal.integrated.env.osx` 清除这些变量，普通终端不受影响。修改后需完整退出 VS Code 再打开；从已配置代理以外的终端用 `code` 冷启动 VS Code 时不会解析登录环境，Codex 将没有代理。Remote SSH 的远端扩展进程不继承本机环境，使用远端自己的网络配置。参见 [Codex 官方安装说明](https://learn.chatgpt.com/docs/ide)。

当前 Codex 界面启动会预加载约 70 MiB 的前端资源。Mac 的 `~/.ssh/config` 已为 `Host ipp1-2271` 设置 `Compression yes`；相同资源的 SSH 传输测试从 26.9 秒缩短到 10.7 秒。压缩需重新建立 SSH 连接后生效，不需要修改 Codex 扩展文件。

## Python 环境

保留 Python 终端自动激活：`python-envs.terminal.autoActivationType` 为 `command`，`python.terminal.activateEnvironment` 为 `true`。Linux 终端明确使用 zsh profile，避免从账户登录 shell 的 csh 启动后再切到 zsh，导致扩展误发 `activate.csh`。正确的新终端会自动执行 `.venv/bin/activate`，无需手动激活。新版激活开关属于 machine 作用域，远端覆盖放在 Remote Settings；项目可设置旧版开关。修改 profile 后需新建终端，已有终端不会改变启动 shell。

Python、Pylance 和 Ruff 直接由上面的安装器安装，不固定版本。Ruff 是 Python 默认格式化器，普通模式空格 `lf` 先执行 Ruff Organize Imports（修复 I001 导入排序）再格式化文件，可视模式格式化选区；使用[官方扩展配置](https://docs.astral.sh/ruff/editors/setup/)。Remote SSH 使用远端扩展和远端 Python 环境。在命令面板运行 **Python: Select Interpreter**，选择项目实际使用的解释器；依赖缺失时先检查解释器是否选对。

空格 `lr` 调用 Python 扩展的 **Run Python File in Terminal**，空格 `x` 调用 **Start Terminal REPL**；后者现在是标准 Python REPL。运行、REPL 和 pytest 都由扩展使用已选解释器，Lua 不再寻找 `.venv`、探测 uv 或选择 Python。uv 项目也应通过 **Python: Select Interpreter** 选择实际环境。

空格 `lt / lT / lp` 分别调用原生 Testing 的当前文件、光标处、全部测试。默认启用 pytest，运行前保存文件；首次在项目中执行 **Python: Configure Tests** 确认测试目录，pytest 需安装在所选环境中。测试定位来自扩展发现结果，不再按文本正则猜测函数；`lp` 运行当前工作区发现的全部测试，结果显示在 Testing 界面。项目可覆盖 `python.testing.*` 设置。参见 [Python 运行](https://code.visualstudio.com/docs/python/run)和 [Python 测试](https://code.visualstudio.com/docs/python/testing)。

断点调试（launch.json、debugpy、envFile，以及调 SGLang 这类多进程推理框架的注意事项）见 [debug.md](debug.md)。

Nano-vLLM 的一次性环境配置记录：`ipp1-2271:/home/xueshih/data/nano-vllm/.venv` 链接到已有的 `/home/xueshih/data/codex-nano-vllm-setup/.venv`，项目 `.vscode/settings.json` 的 `python.defaultInterpreterPath` 指向 `${workspaceFolder}/.venv/bin/python`。VS Code 当前选择的也是这个解释器。该链接供现有运行快捷键复用，不由安装器维护，也不需要修改 Nano-vLLM 源码。已有解释器选择以 **Python: Select Interpreter** 为准。

## Remote 使用方式

当前验收目标为 `ssh xueshih@ipp1-2161`，项目 `/home/xueshih/data/nv`，Linux/GCC 13.3。Remote-SSH 已安装，安装器也包含它。通过 Remote-SSH 打开该目录，选择任意当前 C++ 文件，在普通模式按空格 `lr`：先保存，再在远端执行 `g++ -std=c++20 -g <当前文件> -o <同名.out> -lpthread`，编译成功后在源码目录运行。编译和程序输出显示在集成终端，Ctrl-t 收起后保留输出/任务。计算在远端完成，本机负责编辑与操作。

Remote-SSH 的默认扩展列表包含 clice、CMake Tools、Python、Pylance、Ruff 和 Tinymist。连接远端后，由 VS Code 安装这些扩展，不再维护下载语言服务器或合并远端设置的脚本。

C/C++ 使用 clice 官方扩展 [clice-io.clice](https://marketplace.visualstudio.com/items?itemName=clice-io.clice)，扩展自带 clice 服务，不需要另外安装；安装器会卸载 clangd 扩展，避免两个语言服务同时处理同一个文件。项目编译参数通过构建系统生成的 `compile_commands.json` 提供，按文件追加、删除参数等配置写在项目的 `clice.toml` 中。在 ccls、clangd 中遇到的问题见 [clice](../docs/clice.md)。

`tasks.json` 提供 C/C++/CUDA 单文件编译和运行，以及 Shell、Lua、R、Nix、Yazi、chmod 和 C++ Insights。所有任务都是原生 `process` Task，命令和参数分别声明，路径中的空格、引号由 VS Code 处理。编译是运行任务的依赖，编译失败时不执行旧 `.out`。C++ 使用 C++20，CUDA 使用 C++17；C 保留原编译参数，仅 macOS 去掉不支持的 `-pg`。任务在当前文件目录执行，运行前由 `task.saveBeforeRun=always` 保存文件。

需要多个源文件、额外库或特殊 CUDA flags 时，在项目 `.vscode/tasks.json` 中声明任务，用空格 `lR` 选择；未提供默认运行 Task 的文件类型（包括 HTML）也打开同一个选择器。采用 CMake 的项目使用微软 [CMake Tools](https://github.com/microsoft/vscode-cmake-tools) 的 Configure、Build、Run Without Debugging 或其贡献的 Tasks，构建目标来自项目自身。参见 [VS Code Tasks](https://code.visualstudio.com/docs/debugtest/tasks)。

采用 VSCode Neovim 官方默认架构：本机 Neovim 处理按键和文本，Remote SSH/Dev Containers 处理文件、语言服务及集成终端。无需在远端复制整套 Neovim 配置，也无需把 `remote.extensionKind` 改为 workspace；当前 macOS 的 Neovim 路径用于本机扩展宿主。连接扩展和所需语言扩展需按实际远端环境安装。

已禁用输入法自动切换，Insert 与 Normal 模式切换时保留当前输入法。修改后重载 VS Code 窗口生效。

本地和远端文件使用相同的扩展命令与用户 Tasks；Remote SSH 工作区的任务由 VS Code 在远端终端执行。已删除 `remote-terminal.js`，VS Code 配置也不再加载 Neovim 的 Python/runner 命令构造器。pytest、Yazi、编译器及其他任务工具需安装在实际执行的机器上。

内置 Tasks 面向 macOS/Linux，使用 PATH 中的工具；需要 Windows 工具链时在项目任务中声明。Task 的终端、重复运行和取消交给 VS Code 管理；Yazi 通过专用 Task 启动，重复触发运行中的任务时由 VS Code 提示处理。Ctrl-t 可收起终端并保留任务。

实施约束：优先复用 Neovim 的纯编辑逻辑、VS Code 原生命令和 Remote 文件接口；单项功能若需要超过约 300 行额外兼容代码，先保留差异并讨论取舍，不继续堆补丁。

## Typst

使用 [Tinymist Typst](https://myriad-dreamin.github.io/tinymist/frontend/vscode.html) 提供 `.typ` 高亮、补全、诊断、跳转、格式化和实时预览。本机安装器与 Remote SSH 默认扩展列表均包含 `myriad-dreamin.tinymist`；当前已连接的远端若尚未安装，可在扩展面板选择安装到 SSH 主机。

普通模式 `,x` 保存文件后执行 `typst-preview.preview`，在 VS Code 内打开实时预览，支持本地及远端文件，不调用浏览器。格式化沿用 `空格 lf`（VS Code Format Document），默认 formatter 为 Tinymist / typstyle；导出 PDF 使用命令面板 **Tinymist: Export PDF**。PDF 是导出产物，日常编辑直接使用内置预览，不需要额外 PDF 阅读器。多文件文档可通过 Tinymist 的 Pin Main 功能固定入口。

## 同窗口切换项目

`workbench.startupEditor=none` 关闭启动欢迎页，扩展安装后的自动 Walkthrough 也已禁用。没有文件打开时，直接用 `,F` 查找文件、`,c` 切换项目或 `空格 ft` 打开文件树；这些入口不依赖 Neovim 初始化。手动打开 Welcome 页时，非输入区域支持 `q` 关闭和 `空格 ft` 打开文件树。

窗口使用 `window.newWindowDimensions=maximized` 在当前桌面最大化打开，`window.restoreFullscreen=false` 避免恢复到 macOS 的独立全屏空间。首次启动的窗口沿用上次尺寸和位置，因此在最大化状态下关闭后，下次也会恢复为最大化。

每个项目单独打开为一个文件夹，通过 `,c` 调用原生 **File: Open Recent**，选择文件夹列表中的 `vllm` 或 `linux`，按 Enter 在当前窗口切换。`window.openFoldersInNewWindow` 设为 `off`，普通打开项目会复用当前窗口。编辑器内的映射修改后需重载一次窗口。

切换后 `,f` 查找文件、`,g` 全文搜索都使用当前项目的范围。选择单个项目文件夹，不把多个独立项目通过 **Add Folder to Workspace** 合在一起，也不选择包含多个项目的 `.code-workspace`。切换会重新加载工作区及语言服务，VS Code 按工作区保存编辑状态。

Mac 也已启用 `window.nativeTabs`：完整退出 VS Code 再启动后，可通过 **Window → Merge All Windows** 把多个项目窗口合并为原生窗口标签页。每个标签页仍是独立工作区，切换已有项目标签页不需要重新加载。该功能会采用原生标题栏；`,c` 仍用于替换当前标签页的项目。

`Ctrl+Shift+T` 在 macOS 下通过原生 **New Window Tab** 新建窗口标签页，编辑器、侧栏和集成终端均可使用。新标签页中可用 `,c` 选择项目。

Mac 合并窗口后，`Alt+1…9` 按顶部原生标签栏从左到右切换项目，`Alt+0` 选择第 10 个；不存在的编号不操作。`Ctrl+J` 切到右侧下一个项目标签，`Ctrl+K` 切到左侧上一个，首尾循环。使用 Hammerspoon 的 `hs.window:focusTab`，仅 VS Code 前台生效，编辑器、侧栏、Codex 和集成终端均可使用；其他应用保留原有 Alt 键位。这里 Alt 是逻辑 Option，与 tmux 使用相同的实体键位置。配置源在 `config/hammerspoon/init.lua`，修改后重载 Hammerspoon。这组跨项目窗口快捷键仅限 Mac，不写入跨平台的 VS Code keybindings.json。原生项目标签右侧显示动态编号，使用同一组 AXTabs 顺序，每 250 ms 更新；第 10 个显示 0。关闭、拖动、合并后自动更新；拖动期间暂时隐藏，切到其他应用后移除。实现位于 `config/hammerspoon/vscode-tab-numbers.lua`，重载 Hammerspoon 生效。

macOS 下，Hammerspoon 将 VS Code 的 `Ctrl+鼠标左键` 转为 `Command+鼠标左键`，可打开链接或跳转定义，原有 Command 点击仍可使用。映射覆盖 Ctrl 悬停、按下、拖动和释放，Shift 保留；Ctrl 键盘快捷键不受此鼠标映射影响。原来的 Ctrl 点击上下文菜单改用鼠标右键。配置源在 `config/hammerspoon/init.lua`，重载 Hammerspoon 生效，无需重载 VS Code。

## 终端的 tmux 键位

使用 VS Code 集成终端的原生命令，仅在终端获得焦点时生效。本地及 Remote SSH 共用这些键位，无需启动 tmux。

| 按键                          | 操作                                               |
| ----------------------------- | -------------------------------------------------- |
| `Alt+h / Alt+k`               | 当前终端组的前一个分屏（左/上）                    |
| `Alt+j / Alt+l`               | 当前终端组的后一个分屏（下/右）                    |
| `Ctrl+u`，松开后按 `c`        | 新建终端组，相当于新建 tmux window                 |
| `Ctrl+u`，松开后按 `)`        | 终端面板移到右侧后上下分屏；US 键位为 Shift+0      |
| `Ctrl+u`，松开后按 `(` 或 `"` | 在当前组中新建分屏；US 键位分别为 Shift+9、Shift+' |
| `Ctrl+u`，松开后按空格        | 在左右和上下排列之间切换分屏                       |
| `Ctrl+u`，松开后按 `!`        | 将当前分屏移到独立终端组；US 键位为 Shift+1        |
| `Ctrl+u Ctrl+u`               | 向终端内的程序发送一次原始 Ctrl+u                  |
| `Ctrl+n / Ctrl+p`             | 下一个/上一个终端组，保留已有映射                  |
| `Ctrl+t`                      | 收起终端面板；从文件树或编辑器按下时打开并聚焦终端 |

`Ctrl+u` 是 VS Code 两段式快捷键的前缀，单独按下会等待第二键；输入错误后可按 Escape 取消。`Ctrl+h` 保留给终端内程序，Backspace 仍按原来的方式删除字符。`terminal.integrated.allowChords=true` 允许终端接收前缀，方向切换等命令加入 `commandsToSkipShell`，避免按键被 shell 或终端内程序消费。进入真正的 tmux 时，`Ctrl+u Ctrl+u` 可将前缀送给里面的 tmux；shell 原有的 Ctrl+u 清行首操作也需双按。

原生终端组的分屏是单行或单列，[方向取决于面板位置](https://github.com/microsoft/vscode/blob/main/src/vs/workbench/contrib/terminal/browser/terminalGroup.ts)。`Ctrl+u )` 仅在终端面板内生效：先把整个面板移到右侧，再分屏，已有分屏也会随之上下排列。`(` 和 `"` 保留原生分屏行为，沿用面板当前方向；不支持嵌套二维网格。`Alt+数字` 继续按 macOS 原生项目标签顺序切换 VS Code 项目窗口，不用于终端组编号。这些操作也不提供 tmux 的 detach/attach 会话功能。

空格和 `!` 用于面板里已有分屏的终端组。空格在底部面板的左右排列和右侧面板的上下排列之间切换。拆出分屏时保留原终端进程。VSCode Neovim 就绪时，焦点跟随拆出的终端。

## 快捷键对照

`Space d t` 打开并聚焦 **Run and Debug** 侧栏，可在编辑器普通模式、文件树或空编辑区使用。

集成终端获得焦点时，`Ctrl+N` / `Ctrl+P` 切换到下一个 / 上一个终端，替代终端内原有的历史记录翻阅行为；本地与 Remote SSH 窗口均使用此配置。

`Ctrl+Shift+C` / `Ctrl+Shift+V` 在 VS Code 内统一用于复制/粘贴：编辑器、输入框和网页视图使用原生剪贴板命令，集成终端使用终端复制/粘贴命令，文件树中复制/粘贴所选文件。

`Ctrl+C` / `Ctrl+V` 保留原有语义：Neovim 中 `Ctrl+C` 退出当前模式，普通模式下 `Ctrl+V` 进入块选择，插入模式下用于输入下一个字符的字面值；集成终端中 `Ctrl+C` 中断程序，`Ctrl+V` 保留 shell 的原有行为。Hammerspoon 对 VS Code 的这两个按键均不做 Command 转换。复制粘贴使用 `Ctrl+Shift+C` / `Ctrl+Shift+V` 或 `Command+C` / `Command+V`。

`Ctrl+F` 在 VS Code 中同样原样传递，文件普通模式使用 Neovim 向下翻页；文件内搜索使用 Vim 的 `/`，或 `Command+F` 打开原生搜索框。

以下编辑器映射在普通模式生效；带“选区”的条目也支持可视模式。插入模式保留 VS Code 原生补全、片段和快捷键。

`,f / ,F / ,c / ,b / ,g` 也可在欢迎页、文件树等没有编辑器焦点的区域使用，通过 VS Code 快捷键处理；`,f`、`,b` 需要 Neovim 已初始化且处于普通模式。输入框和终端除外。编辑器内仍交给 Neovim，避免截断其他逗号前缀映射。普通模式依次按逗号、`f`，中间不输入空格；编辑器内按键间隔需小于原配置的 300ms。

| 按键                           | 行为                                                 | 还原程度                                                                                                                                                                             |
| ------------------------------ | ---------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Vim 动作、文本对象、寄存器、宏 | 真实 Neovim 编辑                                     | 原生；插入模式和 `.` 有扩展固有差异                                                                                                                                                  |
| `,q`、`@j`、`@k`               | 录制宏；给单词添加反引号、双引号                     | 已测试                                                                                                                                                                               |
| `,y / ,p / ,d`                 | 系统剪贴板复制、粘贴、删除；支持选区                 | 接 VS Code 剪贴板 provider，保留普通寄存器                                                                                                                                           |
| `ys / ds / yss` 等             | surround                                             | 已测试；`cs` 留给水平分屏，与原配置一致                                                                                                                                              |
| `f / F / t / T`                | Leap 增强查找和重复遍历                              | 复用原逻辑；已测试 `f/t` 和 `df`、`vf`                                                                                                                                               |
| `s / S`                        | Leap 当前窗口、其他 Neovim 窗口跳转                  | 保留原映射；用户已确认 `S` 跨分屏可正常使用                                                                                                                                          |
| `,f / ,F / ,c / ,b`            | 相对路径搜索、原生快速打开、最近项目、全局文件列表   | `,f` 只查工作区实际文件并遵循 ignore 规则；`,F` 使用原生 Quick Open，输入查询时排除历史候选；`Ctrl+B` 也可打开 `,b` 列表，按项目相对路径选择并在当前分屏打开；跨组去重，无 frecency 数据库 |
| `,g / ,G`                      | Quick Search、搜索当前单词                           | 对应 Telescope `live_grep` / `grep_string`：弹出列表，移动时预览，无正则和 include/exclude；`,G` 用 Quick Open 的 `%` 前缀预填当前单词；遵循 VS Code 排除规则 |
| `,o / ,s`                      | 当前文件符号、工作区符号                             | 依赖对应语言扩展                                                                                                                                                                     |
| `,k`                           | 选择配色主题                                         | 使用 VS Code 主题选择器                                                                                                                                                              |
| `,a`                           | 整理系统剪贴板中的 GDB backtrace                     | 与终端 Neovim 共用 `usr/backtrace.lua`，写回系统剪贴板                                                                                                                               |
| `ma` / `,m`、`mm`、`mM`、`mc`  | 查找书签、直接切换书签、添加带备注的书签、打开书签栏 | `mm` 无需输入，再按取消；`mc` 聚焦书签栏并高亮第一项，栏内 `j/k` 上下、`h/l` 折叠/展开、`o`/Enter 跳转，`mc` / `q` / Esc 收起，Tab 与 Source Control 相同地循环到 Outline 或编辑区；书签行内的编辑/删除按钮已移除（原生列表会让 Tab 先进入这些按钮），改用右键菜单；由 Bookmarks 扩展跨会话保存，支持 Remote SSH                                                                          |
| `,x`                           | Markdown 预览、Python/shell 加执行权限、C++ Insights | 跟随文件类型，本地及 Linux 远端均适配；Typst 在 VS Code 内实时预览                                                                                                                   |
| 空格 `1…9/0`、Tab              | 按统一编号聚焦侧栏或编辑组、循环切换                 | 数字：左侧栏 → 各编辑组 → 右侧栏，隐藏侧栏跳过，`0` 为第 10 区；Tab：各编辑组 → 文件树 / Source Control / 书签 → Outline → 第一个编辑组；编辑器内仅普通模式生效，不存在的编号不操作 |
| `cg / cs / cm / cn`            | 向右分屏、向下分屏、只保留编辑区、大纲               | `cm` 合并组、收起两侧栏并保留标签；文件树和 Outline 内也可使用                                                                                                                       |
| `ca` 后按 `hjkl`               | 连续调整当前区域大小，Esc/q/Enter 退出               | 编辑分屏、文件树、Outline、Source Control、书签栏和面板均可使用；使用 VS Code 原生调整步长                                                                                              |
| `q`、空格 `bd`                 | 关闭当前分屏、删除当前文件 buffer 的全部视图         | `q` 将该组标签保留到另一组，也可关闭空分屏；树内 `q` 收起文件树。`bd` 关闭所有组中同一 URI 的文本标签，保留空分屏及未保存内容确认；退出使用空格 `q`                                  |
| 空格 `fs / fo / ft`            | 保存、文件树定位、打开或聚焦文件树                   | 文件树内空格 `ft` 关闭侧边栏；编辑器内 `ft` 打开或聚焦文件树；Git diff 中 `fo / ft` 改用 Source Control，见下方 Source Control 一节 |
| `gd / gD / gi / gr / K`        | 定义、声明、实现、引用、悬浮文档                     | 使用 VS Code 语言服务；`gr` 排除定义和声明，只有一个引用时直接跳转；多个引用时在列表按 Enter 或双击结果跳转并关闭预览；`Esc` 或 `q` 取消                                             |
| `gj`                           | 跳到当前函数头；已在函数头时跳到外层或前一个函数     | 使用 Outline 的语言服务符号，支持方法、构造函数和嵌套函数；跳到函数名所在行的首个非空白字符，保留 `gr` 查引用                                                                        |
| 空格 `la / ln / ls`            | 代码操作、重命名、参数提示                           | 使用 VS Code 语言服务                                                                                                                                                                |
| 空格 `lf / lc`                 | 格式化、注释；支持选区                               | 普通模式格式化文件，可视模式格式化选区；Markdown 始终格式化全文                                                                                                                      |
| `gn / gN`、空格 `lj / lk`      | 当前文件诊断前后                                     | 对齐 Neovim `goto_next/goto_prev` 的当前 buffer 语义                                                                                                                                 |
| `gw`、空格 `lq`                | Problems 面板                                        | 替代 Telescope/loclist                                                                                                                                                               |
| 空格 `sb / sp / sP / ss / sS`  | 文件内查找、项目替换、替换当前单词、Search 视图      | `sp` 也支持选区；`ss` / `sS` 打开底部 Search 视图（`sS` 预填当前单词），用于正则、include/exclude 及大量结果；无 Telescope 模糊逐行列表                                                                                                                                           |
| Ctrl-o、Ctrl-i、空格 `i`       | 返回、前进                                           | VS Code 历史；Ctrl-i 直接由 VS Code 处理                                                                                                                                             |
| 空格 `tw / th`                 | 切换折行、清除 Vim 搜索高亮                          | `th` 不清除 VS Code 查找框的匹配                                                                                                                                                     |

Markdown 的 `,x` 打开侧边预览后，将焦点恢复到原源码分屏并保留选区，避免 Vim 按键落入预览 Webview；本地与 Remote SSH 使用相同行为。在预览页按 `Esc` 可通过原生 `markdown.showSource` 返回源码。

文件树等非编辑区域也可依次按 `c`、`a` 进入调整模式，再连续按 `h/j` 增大、`l/k` 缩小当前区域。使用原生 **Increase/Decrease Current View Size**：侧栏调整宽度，底部面板调整高度；编辑区仍按 `h/l` 调宽度、`j/k` 调高度。在这些区域用 `Esc`、`q`、`Enter` 或 `Ctrl+C` 退出后恢复树导航；编辑器内仍支持其他键退出并执行原映射。输入框和终端保留文字输入，不接管 `ca`。新增 Lua/JS 桥接后需执行 **Developer: Reload Window**。

Markdown 使用 [Prettier](https://github.com/prettier/prettier-vscode) 格式化，不启用 Markdown lint。普通、可视模式的 `空格 lf` 均调用原生 **Format Document**，整理整份文档的列表、缩进、空行和表格；命令面板和右键菜单中的 Format Document 同样可用。Prettier 不支持 Markdown 的 Format Selection，所以可视模式也格式化全文，避免选区命令误用 Ruff 的 Markdown provider；其他语言的可视模式 `空格 lf` 保留原生选区格式化映射。若日志提示 Markdown 格式化需要 preview mode，请检查 `[markdown].editor.defaultFormatter` 是否被改为 Ruff，并恢复为 `esbenp.prettier-vscode`。

设置只为 `[markdown]` 指定 Prettier，保留手动格式化（`editor.formatOnSave=false`）；`prettier.proseWrap=preserve` 保留正文换行，`prettier.embeddedLanguageFormatting=off` 不改写 fenced code block 内的代码。`prettier.useEditorConfig=false` 避免只有缩进配置的 `.editorconfig` 使扩展跳过上述 VS Code 默认参数；项目自己的 Prettier 配置仍优先于这些默认值。安装器和 Remote SSH 默认扩展列表均包含 `esbenp.prettier-vscode`；安装器会卸载旧的 markdownlint，已有远端连接需安装 Prettier 并卸载 markdownlint。预览继续使用原生功能，`,x` 行为不变。修改后执行 **Developer: Reload Window**。

文件树每级缩进设为 20px，并始终显示层级参考线，方便区分嵌套目录；使用 `workbench.tree.indent` 和 `workbench.tree.renderIndentGuides`，也会作用于其他采用同类树控件的视图。

默认绝对行号、不折行、当前行高亮、取消预览标签，右侧文件树逐层显示目录，并与 nvim-tree 一样隐藏 Git 忽略文件。各分屏的标签栏隐藏，使用 `,b` 按项目相对路径选择全局已打开文件，在当前分屏切换。编辑器普通模式和文件树之外的非输入区域也可用 `Ctrl+B`。VS Code 的原生标签仍分别属于各编辑组。补全列表打开时 Tab/Shift-Tab 切换候选，Enter 确认；没有候选时保留片段跳转和缩进。离开编辑器或窗口失焦时自动保存；无文件名的新文档仍需手动选择保存位置。

在文件树里，`Ctrl+F` 向下翻一页，`Ctrl+B` 向上翻一页。
关闭光标所在符号的自动引用高亮和选中文本的同词高亮，隐藏每个编辑器分屏右侧的纵向滚动条及位置标记栏，滚动条宽度设为 0，并隐藏光标位置标记；鼠标滚轮、键盘滚动、主动搜索和 `gr` 查引用仍可使用。

界面隐藏右侧 Activity Bar、编辑器操作图标、顶部命令中心和布局按钮；空格 `ft` 打开文件树，`,F` 按文件名搜索。macOS 普通窗口的系统标题栏无法通过 VS Code 原生设置完全移除；需要全部隐藏时使用 **View → Appearance → Full Screen**（Ctrl-Cmd-F）。

文件树关闭 Problems 的错误、警告装饰，保留 Git 的状态颜色和标记（如 M/U）；编辑器中的诊断提示及 Problems 面板仍可正常使用。

Outline 单独放在左侧 Secondary Side Bar，文件树留在右侧 Primary Side Bar。`cn` 聚焦 Outline，Outline 内 Tab 回到第一个编辑组，`q` 收起左栏。大纲隐藏变量和常量，保留类、函数、方法等结构；原生过滤按符号类型生效，模块级变量和常量也会隐藏。视图位置由 VS Code 的用户布局状态保存，不在 settings.json 中；新机器需对 Outline 执行一次 Move View → New Secondary Side Bar。

`空格 数字` 将可见侧栏和编辑组统一编号：例如 Outline、一个编辑组、文件树同时显示时，`空格 1/2/3` 分别聚焦这三处；收起 Outline 后，编辑区变为 1、文件树变为 2。每个侧栏占一个编号，右栏切换到 Source Control 或书签时沿用该编号。编辑组按 VS Code 的布局顺序排列（含空编辑组），`0` 代表第 10 区，越界不创建分屏或打开隐藏侧栏。这组按键在编辑器普通模式、空编辑组和两侧栏的非输入区域生效，输入框、终端和其他 Vim 模式保留原行为；Tab 循环及 `cn` 不变。修改后执行 **Developer: Reload Window**。

`node vscode/tests/check-focus-window.mjs` 验证侧栏开关与左右位置、已有及空编辑组、越界保护、`1…9/0` 和快捷键的输入区域限制；`nvim --headless -u NONE -l vscode/tests/check.lua` 检查原生快捷键到 Lua/JS 的桥接。

编辑器内的 Space 组合全部由 Neovim 解析；原生单个 Space 只记录侧栏是否可见，再一并转发给 Neovim。不要在编辑器内添加原生 `space …` 多段快捷键，否则 VS Code 会截获整个 Space 前缀，使 `空格 gs`、`空格 lr` 等映射失效。侧栏和空编辑组内才使用原生数字组合。`vscode/tests/check-space-prefix.cjs` 可在隔离的真实 VS Code 配置中验证单键转发、`gs`/`lr` 分派及数字聚焦。

Search 独立放在底部 Panel，空格 `ss` / `sS` 会在底部打开搜索；Quick Search 列表中的 **Open in Search View** 也会把结果转到这里。Search 内按 `Esc` 收起面板并返回编辑区；结果列表内还可按 `q` 退出，或按 Tab 返回编辑区并保留搜索面板（输入框内的 `q` / Tab 保持原有输入和导航行为）。此位置同样由用户布局状态保存；新机器对 Search 执行 Move View → New Panel，并将 Panel 位置设为 Bottom。

### 第二轮补齐的空格映射

Git 改动导航使用 `]c` / `[c`，分别跳到下一处/上一处改动，支持源码编辑器和 diff 编辑器。日常可先查看 diff，再暂存文件或选区。

Git 快捷键使用 VS Code 内置 Git、Source Control、Timeline 和 GitLens 的整文件 blame，本地与 Remote SSH 使用同一套命令，不再创建终端运行 Git 命令。Source Control 隐藏提交消息框和列表中的操作按钮（`git.showCommitInput=false`、`scm.showActionButton=false`），避免 `j/k` 导航误入；改动列表中按 `Ctrl+C` 调用 **Git: Commit**；也可从命令面板运行。默认通过提交信息编辑器填写消息；写完按 `Ctrl+d` 保存消息并调用 `git.commitMessageAccept` 完成提交，沿用 gitui 的确认键，普通/插入模式均生效；也可保存后使用编辑器右上角的确认按钮。该快捷键仅在 `git-commit` 编辑器内生效。`空格 gl` 把当前文件 URI 交给 `files.openTimeline`，可查看文件提交历史；Timeline 也可能包含本地保存历史，可用视图筛选器选择 Git。

普通模式下按 `空格 gb` 调用 GitLens 的 `gitlens.toggleFileBlame`，在代码左侧显示整个文件逐行的提交信息，类似 GitHub Blame；再次按下关闭。GitLens 已加入安装器和 Remote SSH 默认扩展列表；已有远端连接需在扩展面板将 GitLens 安装到对应 SSH 主机。修改后执行 **Neovim: Restart Extension** 或 **Developer: Reload Window**。`空格 gB / gm` 保持未映射；`空格 gx` 开关原生行尾 blame，悬停查看提交详情。参见 [GitLens File Blame](https://help.gitkraken.com/gitlens/gitlens-features/#file-blame) 和 [VS Code 原生历史与 blame](https://code.visualstudio.com/docs/sourcecontrol/history)。

在 Changes 中按 Enter 打开 diff，右侧普通模式下 `,hs` 暂存光标所在 hunk，`,hl` 只暂存当前行；用 `V` 选择若干行后按 `,hs` 只暂存选中行。在 Staged Changes 的 diff 右侧，`,hu` 取消当前行的暂存，Visual 模式下取消选中行的暂存；选中完整 hunk 即取消该块的暂存。`,hr` 还原光标所在的整个未暂存 hunk。以上保留 Neovim 的 `s/u/r` 和插入模式按键。

Source Control 使用单键操作。`空格 gs` 打开视图并直接聚焦改动列表。

Source Control 路径展示限制（2026-11-11 核查）：当前 VS Code 原生列表以文件名为主标签，目录路径作为旁边的灰色说明；没有设置可将每行改成连续的完整路径（如 `src/foo/bar.ts`）。`scm.defaultViewMode` 只能选择列表或目录树，`scm.defaultViewSortKey=path` 只改变排序，不能改变标签格式。本次保留现有展示，不切换目录树，也不引入自定义界面。

`workbench.tree.expandMode=doubleClick` 让导航使用的 `list.selectAndPreserveFocus` 不再切换分组或目录的折叠状态；鼠标单击选中，双击或点击箭头展开/折叠，键盘 `h/l` 继续手动控制。这是全局树设置，也作用于文件树。原生 `j/k` 和方向键仍会经过分组标题，目前不会自动跳过该行。

| 位置                            | 按键                | 操作                                                                                |
| ------------------------------- | ------------------- | ----------------------------------------------------------------------------------- |
| 改动列表                        | `j / k` 或 `↓ / ↑`  | 下一项 / 上一项，并自动预览所选文件的 diff；焦点保留在列表                          |
| 改动列表                        | `h / l`             | 折叠 / 展开分组或目录                                                               |
| 改动列表                        | `o / Enter`         | 进入所选文件的 diff 编辑区                                                          |
| 改动列表的文件项                | `e`                 | 打开所选文件的工作区源码并聚焦编辑区                                                |
| 改动列表                        | `d / D`             | 全部未暂存 / 已暂存改动的 diff                                                      |
| 改动列表的文件项                | `s`                 | 暂存所选文件；在 Staged Changes 中取消该文件的暂存，然后返回列表                    |
| 改动列表                        | `Ctrl+C`            | 开始提交，调用原生 Git: Commit                                                      |
| 提交信息编辑器，普通/插入模式   | `Ctrl+d`            | 保存提交消息并确认提交（沿用 gitui）                                                |
| 改动列表                        | `a`                 | 暂存全部改动                                                                        |
| 改动列表                        | `U`                 | 取消全部暂存                                                                        |
| 改动列表                        | `r`                 | 刷新                                                                                |
| 改动列表                        | `p`                 | Push                                                                                |
| Source Control 非输入区域       | `q`                 | 关闭 Git diff 编辑器，收起 Source Control 并返回编辑区                              |
| Source Control（含 clean 仓库） | `Esc`               | 关闭 Git diff 编辑器，收起 Source Control 并返回编辑区                              |
| 未暂存 diff 右侧，普通模式      | `s`                 | 暂存当前整个文件，然后返回改动列表                                                  |
| 已暂存 diff 右侧，普通模式      | `u`                 | 取消当前整个文件的暂存，然后返回改动列表                                            |
| diff 右侧，普通模式             | `q`                 | 返回改动列表                                                                        |
| Git diff 编辑区，普通模式       | `gf`                | 打开对应的工作区文件，沿用当前光标行列，聚焦源码编辑区                              |
| diff 编辑区，普通模式           | `Shift+J / Shift+K` | 在已打开的 Git diff 中切换下一个 / 上一个文件，按标签和编辑组顺序循环，跳过普通文件 |
| diff 编辑区，普通模式           | `空格 f t`          | 展示并聚焦 Source Control，保留列表原有位置；普通文件中仍打开文件树                 |
| diff 编辑区，普通模式           | `空格 f o`          | 展示并聚焦 Source Control，选中当前 diff 对应的文件；普通文件中仍在文件树中定位     |

`空格 f o` 通过原生 `scm.autoReveal` 选中文件：执行期间临时在用户设置中开启该项，重新显示 Source Control 后恢复原值，其余时间仍保持关闭；因此会短暂收起再展开侧栏，`settings.json` 写入两次但内容不变。原生定位只匹配工作区路径，已暂存 diff（右侧为 Index 的 `git:` URI）无法定位，此时同 `空格 f t` 只聚焦列表。

`s/u` 完成后只恢复列表焦点，不再强制跳到资源分组标题；diff 中 `q` 返回列表也保留原有位置。关闭 `scm.autoReveal`，避免切换或清理 diff 编辑器时自动改写列表选中项。文件暂存或取消暂存后从原列表消失时，后续焦点由原生列表更新处理。

`Shift+J/K` 保留目标 diff 的左右 revision 和所在编辑组，包括暂存/未暂存版本及 Remote SSH URI；左右两侧普通模式均可使用，普通文件及 Visual/Insert 模式保留 Neovim 原行为。它切换已打开的 diff 文件；文件内改动块仍使用 `]c` / `[c`。

在 Git diff 右侧用 `]c` / `[c` 选择 hunk，再按 `gf` 打开工作区源码，按 `i` 开始编辑。`gf` 调用原生 `git.openFile`，沿用行号而不做版本间行号转换；若 Index 与工作区之间已有增删行，位置可能偏移，左侧旧版本同理。

普通源码中的 `gf` 打开光标下的文件路径（Neovim 的 `<cfile>`）：相对路径先按当前文件目录查找，再查当前工作区根目录及其他工作区根目录；绝对路径直接打开。本地和 Remote SSH 均通过 VS Code 文件接口读取，远端路径保留对应主机；在当前编辑组打开，找不到文件时显示提示，不创建文件。跳转声明仍使用 `gD`。Visual/Insert 模式不变。修改后执行 **Neovim: Restart Extension** 或 **Developer: Reload Window** 生效。

导航和 Git 列表操作只在 `focusedView == workbench.scm && listFocus && !inputFocus` 时生效；`q` 适用于 Source Control 的全部非输入区域。`q` / `Esc` 离开 Source Control 时，先运行原生 `git.closeAllDiffEditors` 清理各编辑组中的 Git diff（包括多文件 diff 汇总），再收起视图并返回编辑区；普通源码标签保留。鼠标收起侧栏不触发这组快捷键的清理。若补全列表或 Quick Open 正在显示，先由原生 Escape 行为处理。仓库 clean、没有改动列表时也可用 Escape 离开。终端及普通源码编辑器沿用原有键位。diff 中 `s/u/q` 使用上下文快捷键，优先于这些键在 Neovim 普通模式中的动作；视觉模式保留原映射。列表内 `s` 先打开所选文件的 diff，再把该 diff 的右侧 URI 显式交给 `git.stageFile` / `git.unstageFile`，避免直接调用 `git.stage` / `git.unstage` 时误用最后一个编辑器文件；可展开或折叠的分组、目录不响应此快捷键。需要改动块或行级操作时继续使用 `,hs / ,hl / ,hu`。多仓库时，原生 Git 命令可能要求选择仓库。

`Git: Revert Selected Ranges` 和 `Diff Editor: Revert` 都会还原选区碰到的整个 hunk，因此未将它们绑定成“仅还原选中行”。目前没有配置精确的行级还原。

| 按键（均以空格开头） | 行为及差异                                                                                                |
| -------------------- | --------------------------------------------------------------------------------------------------------- |
| `aa / ad`            | 插入 UUID HTML 注释、去除行尾空白                                                                         |
| `bc`                 | 关闭不可见且未修改的文本标签；保留可见文件和特殊标签                                                      |
| `ga / gp`            | Git stage all、push；使用 VS Code Git 的当前仓库上下文                                                    |
| `gd`                 | 查看当前文件的 Git diff                                                                                   |
| `gS`                 | 暂存当前文件；Visual 模式下只暂存选区中的改动                                                             |
| `gx`                 | 切换 VS Code 行尾 blame 装饰，默认关闭                                                                    |
| `gb`                 | GitLens 整文件逐行 blame，显示在代码左侧；再次按下关闭                                                     |
| `gs`                 | 打开原生 Source Control 面板                                                                              |
| `gh / gH`            | 未暂存/已暂存改动的多文件 diff 汇总；编辑器和 Changes 等非输入区域均可使用，没有相应改动时由 VS Code 提示 |
| `gl`                 | 当前文件的原生 Timeline 历史视图                                                                          |
| `lt / lT / lp`       | Testing 当前文件、光标处、工作区全部测试；Python 使用所选解释器和 pytest                                  |
| `x`                  | Python 扩展的终端 REPL，使用所选解释器                                                                    |
| `lr`                 | Python 调用官方运行命令；C/C++/CUDA/sh/Lua/R/Nix 使用用户 Task，其他类型打开 Task 选择器                  |
| `lR`                 | 选择 VS Code Task；项目命令需要配置 tasks.json，不再读取 code_runner 的项目表                             |
| `y`                  | 终端 Yazi；不具有原插件打开文件后自动接回编辑器的能力                                                     |
| `t7 / t8`            | 切换第 75/81 列标尺；不修改文本折行                                                                       |
| `q`                  | 有终端时阻止退出；无终端时保存全部并关闭 VS Code 窗口。VS Code API 无法完全复用原终端前台进程判断         |

另补齐 `gx` 打开链接。Ctrl-t 使用 VS Code 原生命令：焦点在编辑器、文件树等终端以外的区域时执行 `workbench.action.terminal.focus`，打开并明确聚焦终端；终端已显示时直接接回终端输入，避免输入仍落在文件树。焦点在终端时再次按 Ctrl-t 收起面板，保留任务；收起命令设置为不传给 shell。运行任务使用各自的专用终端，已结束的终端由 Tasks 复用；Python 运行和 REPL 的终端由 Python 扩展管理，测试由 Testing 管理。

文件树内 `h` 与原 nvim-tree 的 `parent_close` 一致：展开的目录直接折叠；文件或已折叠的目录则移到父目录并立即折叠。目录上 `l` 显式展开，已展开时进入第一个子项；`Enter` 切换展开/折叠，均不依赖全局 `workbench.tree.expandMode`。文件上的 `l/Enter` 和 `j/k`、`a/d/r` 保留扩展自带行为；补齐 `o` 打开文件/切换目录、`p` 打开文件且保留树焦点、`yn/yy/yp` 复制文件名/绝对/相对路径、Ctrl-r 刷新、`R` 收起全部目录、Tab 依次聚焦可见的 Source Control、Outline，最后回到第一个编辑组。Source Control 的 Changes 列表内也支持这个循环，提交信息输入框保留原有 Tab 行为。`I` 切换 Git 忽略过滤（通过用户设置，跨窗口和重启保留）；`?` 打开筛选后的 VS Code 文件树快捷键列表。扩展自带 `y/x/p` 的复制剪切粘贴与原文件树不同，其中 `p` 已改为原习惯，粘贴文件请用原生菜单或 Cmd-v。

单文件夹工作区的项目根目录是隐藏的树根。在最外层文件或已折叠目录上再按 `h`，清除条目选择，随后 `a` 会在项目根目录创建；目录仍展开时，先按一次 `h` 折叠，再按一次 `h` 回到根目录。`a` 输入 `目录名/` 创建文件夹，输入普通名称创建文件；`Shift+A` 直接新建文件夹。选中子目录时仍在该目录内创建。多文件夹工作区可直接选中相应根目录。

## 差异和下一轮

仍未迁移的空格命令：`at`（翻译）、`tb`（textwidth 硬折行）、`tg`（休息提醒）、`tm`（表格模式）、`tr`（rsync）、`ts`（拼写检查）、`tt`（透明背景）。原配置中 `e` 只出现在 lazy 加载键列表，没有实际映射，不计作可迁移功能。

此外仍未迁移：Git 文件专用搜索（原 `,F`，现改为原生 Quick Open）、`,h/i/j` 等 Telescope 列表，which-key 提示、undo tree、Shell snippets。函数头跳转已用 `gj` 和语言服务实现；输入法自动切换已禁用。书签使用 [Bookmarks](https://github.com/alefragnani/vscode-bookmarks) 扩展，本机安装即可用于 Remote SSH；设置 `bookmarks.saveBookmarksInProject` 后保存到各项目的 `.vscode/bookmarks.json`（相对路径），提交到项目仓库即可在多台机器间同步；项目若忽略 `.vscode/`，需单独放行该文件。开启前存于工作区状态的旧书签不会自动写入文件，在已打开的窗口中再切换一次书签即会连同现有书签一起保存；也不自动导入旧 Neovim 书签。Shell 片段包含大量变量及非执行型笔记，未自动转换，以免变量被 VS Code 当作占位符改写。没有这些前缀映射时，按键会按 Vim 原生语义处理。

视觉/编辑差异：已安装并启用 Catppuccin Frappé，与 Neovim 使用同一配色分支；语法高亮仍由 VS Code 语言支持决定，不保证逐 token 相同。编辑器与集成终端使用 FiraCode Nerd Font，当前编辑器字号 22，集成终端字号 18；如果曾用快捷键临时缩放终端，实际观感可能仍有差异。`formatoptions` 对 VS Code 插入模式的自动续写注释不生效。原 `undofile` 的跨进程撤销不能当作 VS Code hot-exit/本地历史的同义功能，仍需单独选择方案。

已为 ipp1-2161 的 C/C++ 安装并验证 clangd 扩展与服务；Python/Pylance/Ruff 的安装和远端环境配置见本文的 Python 环境一节。其他语言也需对应扩展。没有 provider 时 VS Code 会提示或不返回结果。pytest、Yazi、编译器也需在执行机器中可用。Neovim 内部不重复启动 LSP。

用户已确认 `S` 跨分屏可正常使用，保留原映射。已在真实 Remote 窗口验证 C++ 语言服务，以及分屏关闭、全局 buffer 删除和布局保留。Leap 标签颜色、跨应用剪贴板、未保存文档提示和失焦保存等细节仍可能与终端 Vim 有观感差异；这些细节未逐项进行 GUI 人工验收，后续按实际使用反馈调整，不宣称完全等价。

## 验证

仓库根目录运行 `nvim --headless -u NONE -l vscode/tests/check.lua`。它实际执行文本编辑、surround、预定义宏、Leap 的普通/可视/操作符跳转，并用桥接替身核对 VS Code 命令和选区映射，确认没有加载终端插件或 LSP。

`,F` 使用 VS Code 原生 Quick Open，与 `⌘P` 相同。`search.quickOpen.includeHistory=false` 让输入查询时只搜索文件，避免混入已删除文件以及 Git `(Index)` / diff 的历史候选；这也会排除其他历史候选。空输入时仍按 VS Code 原生行为显示最近打开记录，其中可能保留已删除文件。

`,f` 使用整条项目相对路径匹配，例如输入 `cutlass` 后浏览该目录的候选，再补充路径缩小范围。它只列工作区实际文件，不读取编辑器历史；多根工作区的相对路径加上根目录名，Remote SSH 保留远端 URI，没有工作区时提示先打开项目。

`,f` 首次打开扫描工作区，可按 Esc 取消；大仓库可能需要等待。之后使用内存缓存，30 秒内重复打开不扫描；缓存过期时先显示旧候选，同时后台刷新。普通文件的新增或删除在刷新后体现；在工作区内创建、修改、删除 `.ignore`、`.gitignore`、`.rgignore` 后，下次打开立即重新扫描。切换工作区、远端主机或更改文件排除/ignore 搜索设置也会使缓存失效，重载窗口或扩展清空缓存。候选不做全量字母排序。

排除规则由 VS Code/ripgrep 原生处理，支持 `.ignore`、嵌套规则、目录和 `!` 否定规则，同时保留 `files.exclude`；旧 `findFiles` API 不自动套用 `search.exclude`。当前配置启用 `search.useIgnoreFiles` 和 VS Code 的实验开关 `search.experimental.useIgnoreFilesInFindFiles`，并用空 include 调用 `workspace.findFiles`，避免正向 `**/*` glob 覆盖 ignore 规则。该开关也会让其他使用旧 `findFiles` API 且未显式禁用排除规则的扩展遵循 ignore 文件。

普通文件标签由 `vscode/buffer-limit.js` 限制为所有分屏合计 12 个；关闭 VS Code 原生 editor limit，避免 Git diff 占用普通文件额度。打开第 13 个普通文件时，关闭最久未使用且已保存、非 sticky、非当前激活的普通文件标签。文本和 Notebook 的本地/Remote SSH 文件计入额度；diff、多文件 diff 汇总、Git 历史、未命名临时预览和其他视图不计数，单独查看 diff 不会关闭普通文件。同一文件在不同分屏打开会分别计数。未保存、sticky 等文件保留，必要时可能暂时超过 12 个；恢复会话时也不立即清理，直到新开普通文件才检查。该逻辑通过 VSCode Neovim 启动，修改后执行 **Neovim: Restart Extension** 或 **Developer: Reload Window** 生效；原有 `q` / `Esc` 离开 Source Control 时清理 Git diff 的行为保留。

`node vscode/tests/check-find-files.mjs` 验证相对路径标签、缓存、ignore 文件与设置变更后的失效、旧扫描隔离、后台刷新及取消、远端 URI、目标编辑组、多根工作区和错误处理；实际模糊排序与大型远端项目的响应时间仍需在 VS Code 中试用。

2026-11-10 在隔离的真实 VS Code 1.144.1 窗口验证相对路径选择器：根目录与嵌套 `.ignore`、忽略目录、通配符、`!` 否定规则及 `.gitignore` 均按原生规则过滤；修改 `.ignore` 后缓存立即失效，下次打开去掉新忽略的文件。`,F` 的原生命令映射另由 `check.lua` 核对。

`,b` / `Ctrl+B` 的文件列表排除 `git:` URI 的暂存区 `(Index)` 和历史快照，保留本地及 Remote SSH 文件；过滤依据是 URI，名称含 `Index` 的普通文件仍显示。修改后执行 **Neovim: Restart Extension** 或 **Developer: Reload Window** 生效。

`node vscode/tests/check-files.mjs` 验证跨组文件选择、去重、Git 快照及特殊标签过滤、普通 Index 文件名保留、目标编辑组和越界编号。当前编号基于所有组的标签顺序；移动或关闭标签会改变编号。

`node vscode/tests/check-buffer-limit.mjs` 验证 6 个普通文件在连续浏览 diff 后仍保留、普通文件 LRU、远端/Notebook、未保存/sticky 保护、会话恢复和监听清理。`node vscode/tests/check-diff-navigation.mjs` 验证跨组 Git diff 切换、首尾循环、暂存/远端 URI、过滤普通文件及连续按键。`空格 f t / f o` 的实现位于 `vscode/file-tree.js`，`node vscode/tests/check-file-tree.mjs` 验证普通文件/diff 分派、临时开启并恢复 `scm.autoReveal`（含失败路径）、暂存/远端/Notebook diff。

`gf` 的 JavaScript 实现位于 `vscode/open-file.js`，由 `init.lua` 加载。`node vscode/tests/check-open-file.mjs` 验证相对/绝对路径、工作区查找顺序、远端主机保留、缺失/目录/权限处理、异步焦点保护及 Git diff 分派。

2026-11-11 在隔离的真实 VS Code 1.145.2 窗口通过 `--extensionTestsPath` 运行 `vscode/tests/check-markdown.cjs`，加载当前用户设置、VSCode Neovim 1.20.1、Prettier 12.4.0 和 Ruff，并在临时工作区放入本仓库的 `.editorconfig`。实际在普通、可视模式发送 `空格 lf`，确认两种模式均由 Prettier 完成全文排版，标题、列表和表格排版生效，正文换行及 fenced JavaScript 代码保持不变，重复格式化无额外修改，且无 Markdown lint 诊断。Ruff 同时启用时未出现 Markdown range/preview 警告，Markdown 默认 formatter 保持为 Prettier。该集成检查仅适用于隔离工作区，会创建 `formatting.md` 和 `formatting-visual.md`，并在工作区父目录输出 `format-report.json`；不代替 Remote SSH 端的实际扩展安装检查。

`node vscode/tests/check-scm-stage.mjs` 验证列表内单文件暂存切换、异步打开 diff 时不误用旧编辑器、部分暂存、新建/删除文件、远端 URI 及临时预览清理。列表 `s` 通过空白临时预览隔离旧编辑器，打开所选文件后自动清理；原生列表打开命令不会等待文件加载，因此不能只顺序调用打开和暂存命令。

原 Vim 的对应行为在 `nvim/lua/usr/nvim-treesitter.lua`：`gj` 调用 Tree-sitter 的 `goto_previous_start("@function.outer")`；VS Code 按当前约定使用 `gl`，由语言服务提供函数边界。`gr` 仍查询引用。

`node vscode/tests/check-function-start.mjs` 验证 `gl` 的内外层函数选择、函数头重复跳转、构造函数、装饰器、远端符号及延迟响应时的光标保护。

`python3 vscode/tests/check-snippets.py` 验证 C/C++/Markdown 全部 18 个自定义片段的覆盖率、CUDA 作用域、数字占位符、Markdown 反引号和 C 字符串转义；存在已安装的 friendly-snippets 时，还检查通用库的 CUDA/C++ 循环、Python 函数和 Shell 条件片段。这些是转换与文件内容检查，不代替在编辑器中试用补全排序和片段展开。

`node vscode/tests/check-preview.mjs` 验证本地及远端 Markdown 预览保留原分屏、选区和焦点；`python3 vscode/tests/check-install.py` 验证用户 Tasks、inputs 的保留、同名任务更新及安装链接的幂等性。`check.lua` 核对原生 Python、Testing 和 Tasks 的快捷键分派，不模拟 VS Code 内部的测试发现或远端进程管理。真实 Remote 连接、工具和扩展仍需在目标环境验收。

2026-11-10 在隔离的真实 VS Code 1.144.1 窗口验收本次迁移：用户 Tasks 成功加载，C/C++ 在带空格和单引号的目录及文件名下编译、运行，运行前保存未保存的改动；故意制造编译错误后确认旧 `.out` 未执行；chmod Task 处理同样的路径正常。Python 2026.10.0 使用临时项目选定的 `.venv` 运行文件；原生 Testing 分别验证当前文件的两个测试、光标所在的单个测试、跨文件全部三个测试。临时项目与用户工作区隔离。

同日通过真实 Remote SSH 窗口在 `ipp1-2265` 的临时目录验收相同用户 Tasks：本机配置直接加载，远端 C/C++ 编译及运行、保存、带空格/单引号路径、编译失败不执行旧产物和 chmod 全部通过，C 任务使用 Linux 的 `-pg` 参数。临时目录已清理。CUDA、R、Nix、Yazi 和 C++ Insights 的真实工具运行，以及远端 Python/Testing 尚未逐项验收，仍以执行机器上的工具安装和项目配置为准。

2026-10-30 曾在 `xueshih@ipp1-2161:/home/xueshih/data/nv` 验收旧 SSH 运行器：编译并运行 `decltype.cpp`、`fold-expression.cpp` 的受控副本（包含带空格/引号路径）；随后在真实 VS Code Remote 窗口打开 `cpp/template/fold-expression.cpp`，输入空格 `lr`，确认预期输出。临时测试副本已清理。此历史记录不作为本次原生 Tasks 迁移的验收依据。

同日 C++ 语言服务验收：`decltype.cpp` 的定义查询返回 1 个位置、引用及重命名预览各 4 处，符号列表与格式化 provider 正常；实际按 `gd` 从调用处跳到第 62 行定义。受控文件用于验证实际 `cg`、`q`、`bd`：删除文件 buffer 后其 3 个视图全部关闭，3 个分屏仍保留，随后可逐个关闭空分屏。重命名和格式化仅查询预览，未修改项目源文件。

2026-10-30 用户实际反馈：`S` 可以正常使用；该项验收依据为用户操作确认，而非自动化探测。

终端启动回归可运行 `nvim --headless '+qa!'`。VS Code 中遇到问题，可查看 Output 的 vscode-neovim 日志，或运行 **Neovim: Restart Extension**。

## 焦点丢失排查记录

2026-11-17，`nv [SSH: viking-prod-583]` 窗口出现 Neovim 快捷键全部无效、无法判断焦点位置的现象，当时活动文件为 `nv/auto/README.md`。

排查确认用户设置和快捷键仍软链接到本仓库；Neovim 进程可通过 RPC 响应，处于普通模式且没有阻塞，当前 buffer 与 VS Code 活动文件一致。通过 `require('vscode').eval` 调用 VS Code API 也能正常返回，因此当时未发现 Neovim 进程或与 VS Code 通信卡住的证据。

当次执行 `workbench.action.focusActiveEditorGroup`，并激活 VS Code 窗口，将焦点切回源码编辑区；随后 macOS 辅助功能接口显示焦点位于 `AXTextArea`。遇到相同现象时，可手动恢复：

1. 切回对应的 VS Code 项目窗口。
2. 按 `Ctrl+Shift+P`，执行 **View: Focus Active Editor Group**。
3. 按 `Esc` 回到普通模式，再试 `j/k` 和其他 Neovim 快捷键。

最初丢失焦点的触发操作和原焦点位置尚未确认，也尚未收到用户对 `j/k` 恢复的确认；以上记录的是已完成的聚焦操作及接口检查，不代表根因已修复。本次未修改快捷键或运行配置。若复发，先记录前一步操作和当时焦点，再检查 Output 中的 vscode-neovim 日志；不要仅凭快捷键无效就认定 Neovim 已卡死。

## 回退

1. 在 VS Code 扩展页卸载 VSCode Neovim，安装 VSCodeVim（首次备份记录版本为 1.32.4）。
2. 先将用户目录的 `settings.json` 和 `keybindings.json` 软链接移除（只移除链接，保留仓库源文件），再从备份恢复普通文件，避免沿链接写回仓库。从上述首次备份将 `settings.json` 复制回 `~/Library/Application Support/Code/User/`。如果安装后新增了设置，先另存当前文件，再合并保留。
3. 首次安装前没有 `keybindings.json`，删除本目录 `keybindings.json` 对应的迁移条目；若没有自行新增条目，可删除整个用户快捷键文件。其他时间的备份若有该文件，则恢复对应备份。
4. 执行 **Developer: Reload Window**。独立插件目录可以保留，不影响终端 Neovim。

参考：[VSCode Neovim 官方说明](https://github.com/vscode-neovim/vscode-neovim#readme)。
