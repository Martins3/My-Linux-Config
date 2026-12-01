# VS Code 中的 Neovim

配置源在本目录；终端 Neovim 的入口和插件配置保持原样。VS Code 使用独立的 `init.lua`，复用 `nvim/lua/usr/` 中的纯编辑逻辑。具体设置、快捷键、Tasks、安装的扩展以本目录的 `settings.json`、`keybindings.json`、`tasks.json`、`init.lua` 和 `install.py` 为准，本文只记录从代码看不出来的约定、原因和限制。

## 安装与更新

在仓库根目录运行 `python3 vscode/install.py`（Windows 用 Scoop 的 `python`），然后执行 **Developer: Reload Window**。前提是 `code` 和 `nvim` 在 PATH 中，仓库位于 `~/.dotfiles`。

- 安装器把用户目录的 `settings.json`、`keybindings.json`、`tasks.json` 软链接到本目录。之后编辑这些文件或在设置界面修改，都直接写入仓库，无需再次运行安装器；新机器或链接断开时再运行。Windows 未开启开发者模式时不能建软链接，安装器改为复制，修改仓库后需重新运行。
- 首次链接时用户独有的设置保留在备份中，冲突项以仓库为准。首轮安装前的备份：`~/Library/Application Support/Code/User/dotfiles-backup-20261030-152939-437641/`。
- Lua/JS 修改需要 **Developer: Reload Window** 或 **Neovim: Restart Extension**。
- macOS 的 `ApplePressAndHoldEnabled=false`（按住 `h/j/k/l` 连续移动）首次需要 **Cmd-Q 完整退出 VS Code** 后重新打开，仅 Reload Window 不够。
- 安装器会删除 Bookmarks 扩展书签栏的行内按钮（原生列表会让 Tab 先进入这些按钮）；扩展更新会恢复它们，需要重新运行安装器。
- Lua 插件和 friendly-snippets 克隆到 Neovim 数据目录的 `vscode-plugins/`，不固定提交，在各自目录 `git pull --ff-only` 更新。自定义片段请编辑 `nvim/snippets/` 下的原文件，再重新运行安装器；生成目录不提交到 Git。
- 视图位置属于 VS Code 的用户布局状态，不在 `settings.json` 中。新机器需要手动做一次：对 Outline 执行 Move View → New Secondary Side Bar；对 Search 执行 Move View → New Panel，并把 Panel 放在底部。
- 已关闭 Workspace Trust，所有项目（包括陌生仓库）都不会进入 Restricted Mode；需要时改回 `true`。

## Codex 与本机代理

Mac 上的 Codex 需要公司代理 `http://10.6.12.95:3128`，但它只属于这台机器的网络，不写入共享的 `http.proxy`。VS Code 从 Dock/Spotlight 启动时会用登录 shell 解析环境，并设置 `VSCODE_RESOLVING_ENVIRONMENT=1`；`~/data/nv/env/zsh` 只在 macOS 的这一步导出 `HTTP_PROXY`、`HTTPS_PROXY`，扩展进程继承后传给 Codex。集成终端再把这些变量清掉。因此：

- 修改后需完整退出 VS Code 再打开；
- 从没有代理的终端用 `code` 冷启动时不会解析登录环境，Codex 将没有代理；
- Remote SSH 的远端扩展进程不继承本机环境，使用远端自己的网络配置。

`openai.codex-audio` 只提供麦克风支持，不能代替主扩展 `openai.chatgpt`。Codex 界面启动会预加载约 70 MiB 前端资源；Mac 的 `~/.ssh/config` 为 `ipp1-2271` 开了 `Compression yes`，同样资源的传输从 26.9 秒降到 10.7 秒。

## Python

Python 语言服务使用 ty，与 Neovim 一致，不使用 Pylance；Python 扩展只负责解释器、终端、运行和测试。项目源码不在仓库根目录、或依赖靠 editable install 的 import hook 找到时，在项目设置的 `ty.configuration`（或 `ty.toml`、`[tool.ty]`）里用 `environment.extra-paths` 指明。运行、REPL、pytest 都使用 **Python: Select Interpreter** 选中的解释器，依赖缺失时先检查解释器；Lua 不再自己寻找 `.venv` 或探测 uv。首次在项目里用 Testing 前执行 **Python: Configure Tests**，pytest 需装在所选环境中。

Linux 终端明确使用 zsh profile：从账户登录 shell 的 csh 启动后再切到 zsh，扩展会误发 `activate.csh`。新版终端激活开关属于 machine 作用域，远端覆盖要放在 Remote Settings。修改 profile 后需新建终端。

断点调试见 [debug.md](debug.md)。

Nano-vLLM 的一次性环境：`ipp1-2271:/home/xueshih/data/nano-vllm/.venv` 链接到已有的 `/home/xueshih/data/codex-nano-vllm-setup/.venv`，项目 `.vscode/settings.json` 指向 `${workspaceFolder}/.venv/bin/python`。该链接不由安装器维护。

## Remote 与 Tasks

采用 VSCode Neovim 的默认架构：本机 Neovim 处理按键和文本，Remote SSH/Dev Containers 处理文件、语言服务和集成终端。不需要在远端复制 Neovim 配置，也不需要把 `remote.extensionKind` 改为 workspace。`remote.SSH.defaultExtensions` 只在连接时补装缺失的扩展；已连接过的远端若要换掉旧扩展，需在扩展面板手动卸载。

C/C++ 使用 clice，项目编译参数来自构建系统生成的 `compile_commands.json`，按文件追加、删除参数写在项目的 `clice.toml` 中；clangd 扩展会被安装器卸载，避免两个语言服务处理同一文件。在 ccls、clangd 中遇到的问题见 [clice](../docs/clice.md)。

内置 Tasks 是面向 macOS/Linux 的单文件编译运行，使用 PATH 中的工具；编译是运行的依赖，编译失败时不会执行旧的 `.out`。多个源文件、额外库、特殊 CUDA flags 或 Windows 工具链，都在项目的 `.vscode/tasks.json` 中声明；CMake 项目使用 CMake Tools。Remote SSH 工作区的任务在远端执行，pytest、Yazi、编译器等需装在实际执行的机器上。

实施约束：优先复用 Neovim 的纯编辑逻辑、VS Code 原生命令和 Remote 文件接口；单项功能若需要超过约 300 行额外兼容代码，先保留差异并讨论取舍，不继续堆补丁。

## 键位约定

键位本身见 `keybindings.json` 和 `init.lua`；文件树内按 `?` 可打开筛选后的快捷键列表。以下是改键位时要遵守的约定和背后的原因。

- **编辑器内的 Space 组合全部由 Neovim 解析。** 原生单个 Space 只记录侧栏是否可见，再转发给 Neovim。不要在编辑器内添加原生的 `space …` 多段快捷键，否则 VS Code 会截获整个 Space 前缀，`空格 gs`、`空格 lr` 等映射会失效。只有侧栏和空编辑组内才使用原生的数字组合。
- **逗号前缀在编辑器内也交给 Neovim。** 否则 VS Code 的组合键会拦截 `,y` 等剪贴板映射。`,f / ,F / ,c / ,b / ,g` 额外在欢迎页、文件树等非编辑器区域用原生快捷键实现。编辑器内两次按键的间隔需小于 300ms。
- **终端里的 tmux 风格键位以 `Ctrl+u` 为两段式前缀。** 单独按下会等待第二键，输错按 Escape 取消。终端需要 `terminal.integrated.allowChords=true` 才能接收前缀，相关命令要加入 `commandsToSkipShell`，否则按键会被 shell 或终端内程序消费。`Ctrl+u Ctrl+u` 发送一次原始 `Ctrl+u`，用于里面真正的 tmux 和 shell 的清行首。`Ctrl+h` 保留给终端内程序。
- **原生终端组的分屏只能是单行或单列**，[方向取决于面板位置](https://github.com/microsoft/vscode/blob/main/src/vs/workbench/contrib/terminal/browser/terminalGroup.ts)，不支持嵌套二维网格，也没有 tmux 的 detach/attach。
- **`Ctrl+C` / `Ctrl+V` 保留 Vim 和终端的原语义**，复制粘贴用 `Ctrl+Shift+C` / `Ctrl+Shift+V` 或 `Command+C` / `Command+V`。
- **仅限 Mac 的键位放在 Hammerspoon**（`config/hammerspoon/`），不写入跨平台的 `keybindings.json`：`Alt+1…9/0` 和 `Ctrl+J/K` 按原生窗口标签切换项目，标签右侧的动态编号，以及把 `Ctrl+鼠标左键` 转成 `Command+鼠标左键`（原来的 Ctrl 点击上下文菜单改用右键）。修改后重载 Hammerspoon，不需要重载 VS Code。

## 行为说明与限制

**项目与窗口**

- 每个项目单独作为一个文件夹打开，用 `,c`（**File: Open Recent**）在当前窗口切换；不要用 **Add Folder to Workspace** 或包含多个项目的 `.code-workspace` 把独立项目合在一起，否则 `,f`、`,g` 的范围会混在一起。
- Mac 开启了 `window.nativeTabs`，完整退出 VS Code 再启动后可用 **Window → Merge All Windows** 合并为原生标签页；每个标签页仍是独立工作区。
- macOS 普通窗口的系统标题栏无法通过 VS Code 设置完全移除，需要全部隐藏时用 **View → Appearance → Full Screen**。

**文件查找**

- `,f` 只列工作区的实际文件，遵循 `.ignore`、`.gitignore` 等规则。为此打开了实验开关 `search.experimental.useIgnoreFilesInFindFiles`，它也会让其他使用旧 `findFiles` API 的扩展遵循 ignore 文件。
- `,F` 是原生 Quick Open。`search.quickOpen.includeHistory=false` 让输入查询时不混入已删除文件和 Git `(Index)` 历史，代价是也排除了有效历史；空输入时仍显示最近记录，其中可能有已删除文件。

**Git 与 Source Control**

- Source Control 列表以文件名为主标签，目录作为灰色说明；没有设置能改成连续的完整路径（`scm.defaultViewSortKey=path` 只改排序）。
- `workbench.tree.expandMode=doubleClick` 是为了让 `j/k` 导航不切换分组的折叠状态；它是全局设置，也作用于文件树。`j/k` 仍会经过分组标题。
- 列表内的 `s` 先打开所选文件的 diff，再把 diff 右侧的 URI 显式交给 `git.stageFile` / `git.unstageFile`。直接调用 `git.stage` / `git.unstage` 会误用最后一个编辑器的文件；原生打开命令也不等待文件加载，所以不能只是顺序调用打开和暂存。
- `空格 f o` 通过临时打开 `scm.autoReveal` 来定位文件：侧栏会短暂收起再展开，`settings.json` 会被写两次但内容不变。已暂存的 diff（右侧是 Index 的 `git:` URI）无法定位，只聚焦列表。平时关闭 `scm.autoReveal`，避免清理 diff 时改写列表选中项。
- diff 中的 `gf` 调用 `git.openFile`，沿用行号而不做版本间的行号转换；Index 与工作区之间已有增删行时位置可能偏移。
- `Git: Revert Selected Ranges` 和 `Diff Editor: Revert` 都会还原选区碰到的整个 hunk，所以没有绑定成"只还原选中行"；目前没有精确的行级还原。

**格式化**

- Markdown 用 Prettier，不启用 Markdown lint。Prettier 不支持 Markdown 的 Format Selection，所以可视模式的 `空格 lf` 也格式化全文，避免选区命令落到 Ruff 的 Markdown provider 上。若日志提示 Markdown 格式化需要 preview mode，检查 `[markdown].editor.defaultFormatter` 是否被改成了 Ruff。
- `prettier.useEditorConfig=false`：只有缩进配置的 `.editorconfig` 会让扩展跳过 VS Code 里设的默认参数。项目自己的 Prettier 配置仍然优先。

**其他**

- `空格 q` 有终端时阻止退出；VS Code API 无法完全复用原终端前台进程的判断。
- `空格 y` 的 Yazi 不能像原插件那样在打开文件后自动接回编辑器。

## 尚未迁移和已知差异

仍未迁移的空格命令：`tb`（textwidth 硬折行）、`tg`（休息提醒）、`tm`（表格模式）、`tr`（rsync）、`ts`（拼写检查）、`tt`（透明背景）。原配置中 `e` 只出现在 lazy 加载键列表，没有实际映射，不计作可迁移功能。

此外仍未迁移：Git 文件专用搜索（原 `,F`，现改为原生 Quick Open）、`,h/i/j` 等 Telescope 列表、which-key 提示、undo tree、Shell snippets。Shell 片段包含大量变量及非执行型笔记，未自动转换，以免变量被 VS Code 当作占位符改写。

书签使用 Bookmarks 扩展，保存到各项目的 `.vscode/bookmarks.json`（相对路径），提交到项目仓库即可跨机器同步；项目若忽略 `.vscode/`，需单独放行该文件。开启前存于工作区状态的旧书签，要在已打开的窗口中再切换一次书签才会写入文件；不自动导入旧 Neovim 书签。

视觉和编辑差异：语法高亮由 VS Code 语言支持决定，与 Neovim 不保证逐 token 相同。`formatoptions` 对插入模式的自动续写注释不生效。原 `undofile` 的跨进程撤销不能当作 VS Code hot-exit/本地历史的同义功能，仍需单独选择方案。Leap 标签颜色、跨应用剪贴板、未保存文档提示和失焦保存等细节可能与终端 Vim 有观感差异，未逐项进行 GUI 人工验收，后续按实际使用反馈调整，不宣称完全等价。

## 验证

- `nvim --headless -u NONE -l vscode/tests/check.lua`：实际执行文本编辑、surround、宏、Leap，并核对原生快捷键到 Lua/JS 的桥接，确认没有加载终端插件或 LSP。
- `node vscode/tests/check-<name>.mjs` 对应同名的 `vscode/<name>.js`；`python3 vscode/tests/check-install.py`、`python3 vscode/tests/check-snippets.py` 检查安装器和片段转换。
- `check-markdown.cjs`、`check-space-prefix.cjs` 要通过 `--extensionTestsPath` 在隔离的真实 VS Code 中运行。
- 这些都不代替真实 Remote 连接、远端工具和扩展安装的验收。终端启动回归可运行 `nvim --headless '+qa!'`。

验收记录：

- 2026-11-10，隔离的真实 VS Code 1.144.1 窗口：用户 Tasks 加载；C/C++ 在带空格和单引号的路径下编译运行，运行前保存，编译失败时不执行旧 `.out`；Python 2026.10.0 用临时项目的 `.venv` 运行文件，Testing 分别验证当前文件、光标处、全部测试。`,f` 的 ignore 规则（根目录与嵌套 `.ignore`、通配符、`!` 否定、`.gitignore`）和修改 `.ignore` 后的缓存失效也在这个窗口验证。
- 同日，Remote SSH 到 `ipp1-2265` 的临时目录：同样的用户 Tasks 在远端通过，C 任务使用 Linux 的 `-pg`。CUDA、R、Nix、Yazi、C++ Insights 的真实工具运行，以及远端 Python/Testing 尚未逐项验收。
- 2026-11-11，隔离的真实 VS Code 1.145.2：`check-markdown.cjs` 在普通、可视模式下确认 Prettier 全文排版、正文换行和 fenced 代码不变、重复格式化无改动、无 lint 诊断；Ruff 同时启用时没有 Markdown range/preview 警告。
- 2026-10-30，`xueshih@ipp1-2161:/home/xueshih/data/nv`：真实 Remote 窗口里 `gd`、引用、重命名预览、`cg`、`q`、`bd` 正常；用户确认 `S` 跨分屏可用。当时验收的是旧 SSH 运行器和 clangd，不作为现在原生 Tasks 和 clice 的依据。

遇到问题先看 Output 的 vscode-neovim 日志，或运行 **Neovim: Restart Extension**。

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
