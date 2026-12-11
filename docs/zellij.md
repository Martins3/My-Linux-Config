# zellij

为什么不去用 Tmux ，原因是，我现在常年
同时和几十个 agent 对话， 为了方便跳转，
tmux 我一般开启两个 session，一个 session 最多 10 个项目，
多一个 zeelij ，我可以维持更多的 agent 并发。

2026-11-23 实际上，zellij 要比 tmux 好
1. 可以配合 agent 工作，存在各种提示功能
2. 拷贝功能
3. tab 没有编号，我在也不需要手动移动 tab 了

## 基本
- https://zellij.dev/documentation/introduction.html
- https://news.ycombinator.com/item?id=26902430
  - 大家的评价是，技术体系很新

启动一个新的布局:
```bash
zellij --layout <name>   # 在 config/zellij/layouts/<name>.kdl 中查找
```

- layout 放在 `config/zellij/layouts`，这是 zellij 默认的 layout 目录，因此 `config.kdl` 不需要设置 `layout_dir`。
  不要把 `layout_dir` 写成相对路径，它是相对启动 zellij 时的 cwd 解析的，不是相对配置目录。
- `layouts/default.kdl` 是新会话的默认布局。
- 配置文件: `config/zellij/config.kdl`

## 当前配置常用入口

快捷键尽量与 [tmux.conf](../config/tmux.conf)（含 tmux 默认键）保持一致。`Ctrl u` 进入 tmux 模式，作用等同 tmux 的 prefix。

不需要 prefix 的按键:

| 按键 | tmux | zellij |
| --- | --- | --- |
| `Alt 1..9`、`Alt 0` | 切到第 1..10 个 window | 切到第 1..10 个 tab |
| `Alt h/j/k/l` | 在 pane 间移动 | 同左（撞到边界不会切 tab） |
| `Ctrl Shift ←/→` | 移动 window 并跟随 | 移动 tab |
| `Ctrl j` | 切到下一个 session | 切回上一个 session（没有就切到下一个） |

Prefix 按键（`Ctrl u` 后再按）:

| 按键 | 作用 |
| --- | --- |
| `Ctrl u` | 向 pane 发送原始 Ctrl+u |
| `(` | 左右分屏 |
| `)` / `"` | 上下分屏 |
| `*` | 新建 floating pane |
| `c` / `n` / `p` / `l` | 新建 / 下一个 / 上一个 / 最近一个 tab |
| `1..9` | 切到对应 tab |
| `,` / `&` / `!` | 重命名 tab / 关闭 tab / 把 pane 拆成新 tab |
| 方向键 / `o` / `;` | 切 pane / 下一个 pane / 最近一个 pane |
| `{` / `}` | 与前 / 后一个 pane 交换位置 |
| `x` / `z` / `Space` | 关闭 pane / 全屏 pane / 下一个布局 |
| `S` | 同步输入（tmux 中是 synchronize-panes） |
| `d` / `s` / `w` / `L` / `$` | detach / session 管理器 / session 管理器 / 上一个 session / 重命名 session |

只有 zellij 才有的功能，放在 tmux 里没有绑定或基本不用的键上:

| 按键 | 作用 |
| --- | --- |
| `Ctrl u P` | 进入 pane mode（`s` 创建 stacked pane，`i` pin floating pane） |
| `Ctrl u t` | 进入 tab mode |
| `Ctrl u O` | 进入 session mode |
| `Ctrl u r` | 重命名 tab（先清空原名） |
| `Ctrl u e` | 在 embed 和 floating 之间切换当前 pane |
| `Ctrl u i` | pin 当前 floating pane |
| `Ctrl g` | 显示或隐藏 floating panes |
| `Ctrl s` | 用 `nvim` 打开当前 pane 的 scrollback（代替 copy mode） |
| `Alt [` / `Alt ]` | 切换 swap layout |
| `Alt +` / `Alt -` | 调整 pane 大小 |
| `Alt p` / `Alt Shift p` | pane grouping |

注意：`Ctrl g`、`Ctrl s`、`Alt [`、`Alt ]`、`Alt +`、`Alt -`、`Alt 方向键` 在 tmux 中会直接传给程序，在 zellij 中则会被拦截。

### 与 tmux 的有意差异：不用 copy mode

tmux 用 `prefix v` / `prefix [` 进入 copy-mode-vi，用 `prefix f` 向上搜索。zellij 不再模仿这套功能，而是直接用 `Ctrl s` 把当前 pane 的 scrollback 交给 nvim 打开：

- 搜索、跳转、选择、复制都用 nvim 原生操作（`/`、`?`、`n`、`v`、`y` 等），比 zellij 的 scroll/search mode 更顺手
- 因此 `Ctrl u [`、`Ctrl u v`、`Ctrl u f` 在 zellij 中不绑定，只用 `Ctrl s`
- 因为使用了 `clear-defaults=true` 且没有定义 scroll / search mode，zellij 自带的 scroll mode 不可用；鼠标滚轮仍然可以直接滚动

`pane/tab/session` 模式里按 `Esc` 或 `Enter` 返回 normal mode。

## 高级特性

### Stacked pane

- `Ctrl u P`，然后按 `s`

在当前 tab 里创建一个 stacked pane，适合在同一块区域叠多个任务，比如 `htop`、日志、测试输出。

### Pin floating pane

- 先用 `Ctrl g` 打开 floating 层，或用 `Ctrl u e` 把当前 pane 变成浮动
- 然后按 `Ctrl u i`

把当前 floating pane pin 住，适合固定一个小日志窗、监控窗、临时 REPL。

### Sync Input

- `Ctrl u S`（tmux 中是同一个键）
- 或 `Ctrl u t` 后按 `s`

当前 tab 里的 pane 同时接收输入，再按一次即关闭。

### Pane Grouping

- `Alt Shift p` 开关 group marking
- `Alt p` 把当前 pane 加入或移出分组

这个功能和 `advanced_mouse_actions true` 配合更自然，适合批量组织一组 pane。

### Session / Layout / Plugin 管理界面

先按 `Ctrl u O` 进入 session mode，然后:

- `w` 打开 session manager
- `l` 打开 layout manager
- `p` 打开 plugin manager
- `c` 打开 configuration
- `a` 打开 about
- `s` 打开 share 面板
- `d` detach 当前 session

这些界面都会以 floating plugin 的形式打开。

## Tab 自动命名

zellij 没有 tmux 的 `automatic-rename`，以前用 zsh 的 `chpwd` hook 调用 `zellij action rename-tab` 实现，有几个问题：

- 改的是当前聚焦的 tab，不是 shell 所在的 tab，后台 tab 里的 `cd` 会改错 tab
- 每次 `cd` 都要启动一个 zellij 进程
- 手动起的名字会被下一次 `cd` 覆盖

现在改用自己写的后台插件 `config/zellij/tab-namer`，在 `load_plugins` 中加载：

- 用每个 tab 中聚焦 pane 的工作目录的 basename 作为 tab 名，家目录显示为 `~`
- 目录取自 shell 进程本身（等同 tmux 的 `pane_current_path`），不依赖 shell 配置
- 只改默认名 `Tab #N` 和插件自己起的名字；用 `Ctrl u ,` 或 `Ctrl u r` 手动改过名的 tab 不再自动改
- 想恢复自动命名，把 tab 名改成空再回车
- 重命名 tab 时不会被插件打断

编译（需要 nix，会通过 rustup 安装带 `wasm32-wasip1` target 的 stable 工具链）：

```sh
~/.dotfiles/config/zellij/tab-namer/build.sh
```

产物是 `~/.local/share/zellij/plugins/tab-namer.wasm`，放在仓库外，避免被 `git clean -dfx` 删掉（以前放在仓库里被删过，tab 就不再自动命名）。

首次使用需要授权（插件需要读取 tab/pane 信息并修改 tab 名）。后台插件不方便弹出授权界面，在 zellij 里执行一次：

```sh
zellij action launch-plugin --floating "file:$HOME/.local/share/zellij/plugins/tab-namer.wasm"
```

注意这里不能写 `file:~/...`：shell 不会展开 `file:` 后面的 `~`，zellij 命令行也不会，最终会去找 `/~/.config/...`。`config.kdl` 里的 `load_plugins` 由 zellij 自己展开 `~`，可以照常写。

在弹出的浮动 pane 中按 `y` 同意，然后用 `Ctrl u x` 关掉这个 pane。授权会记录在 zellij 的缓存目录中，之后新建的 session 会自动加载插件。

只有 `load_plugins` 加载的才是真正的后台插件，不属于任何 tab。用 `zellij pipe --plugin ...` 或 `launch-plugin` 临时加载的插件会挂在当时聚焦的 tab 里（`zellij action dump-layout` 能看到一个隐藏的 floating pane），关掉这个 tab 插件就没了。
`load_plugins` 在每次有 client attach 时加载。插件文件缺失时 attach 的 session 不会自动补上，补上文件后 detach（`Ctrl u d`）再 attach 即可，不需要新开 session。

脚本里用 `zellij action` 时一定要带 `-s <session>`：`ZELLIJ_SESSION_NAME` 环境变量不起作用，不带 `-s` 会作用到当前 session。

## Session 序列化与恢复（resurrect）

相当于 tmux 的 tmux-resurrect + tmux-continuum，但是内置且默认开启（`config.kdl` 中 `session_serialization` 未关闭）。

- zellij 定期（`serialization_interval`）把每个 pane 的前台进程记成 `command`，写到
  `~/Library/Caches/org.Zellij-Contributors.Zellij/contract_version_1/session_info/<hash>/session-layout.kdl`
- 非正常结束的 session 会在 `zellij ls` 中显示为 `EXITED - attach to resurrect`，例如：
  - `Ctrl q` 退出（结束整个 session，但不会先逐个关闭 pane）
  - `zellij kill-session <name>`
  - 机器重启、注销，zellij server 崩溃
  - 升级 zellij 版本（旧版本的 server 退出后，会话只能靠序列化文件恢复）
- 关闭终端窗口只是 detach，不会变成 `EXITED`；逐个 exit 所有 pane 也基本不需要恢复。

恢复时所有命令 pane 都带 `start_suspended true`，会显示:

```
Waiting to run: /bin/bash /Users/xueshih/.local/share/ssh-tunnel-monitor/claude-launch.sh
<ENTER> run, <ESC> drop to shell, <Ctrl-c> exit
```

这是安全保护，避免恢复时自动重跑 `rm`、部署脚本之类的命令。`Enter` 执行，`Esc` 丢弃命令进入 shell，`Ctrl-c` 关闭 pane。
与 tmux-resurrect 的区别：tmux-resurrect 只自动恢复白名单程序（vim、less、man 等），zellij 记录所有命令但一律先暂停。

新建 session 也出现这个提示，通常是因为名字和某个 `EXITED` session 相同（`zellij attach -c <name>` 或 session manager 里输入的名字），实际上是在恢复旧 session。
判断依据：恢复出来的 session 使用的是旧布局（例如带 status-bar），而不是 `layouts/default.kdl`。

处理方式：

```bash
zellij ls                                  # 查看 EXITED session
zellij delete-session <name>               # 删除不需要的（或 zellij delete-all-sessions）
zellij attach <name> --force-run-commands  # 恢复时直接运行命令，不提示
```

- 不需要恢复功能：`config.kdl` 中设置 `session_serialization false`，代价是 kill / 重启 / 升级后无法找回布局
- 只想记住部分命令（类似 tmux-resurrect 的白名单）：用 `post_command_discovery_hook` 改写被记录的命令

## 这份配置里我显式打开的行为

- `stacked_resize true`
  - resize 太小时允许 pane 进入 stacked 形态
- `advanced_mouse_actions true`
  - 开启更完整的鼠标 hover / pane grouping 交互

## 备注
- 配置使用 `clear-defaults=true`，没有显式绑定的模式就没有任何按键；scroll / search mode 是有意不配置的，用 `Ctrl s` 代替。

## 插件
- https://zellij.dev/news/new-plugin-system/

暂时没有很强的插件需求了

## 逐渐解决的问题
- https://github.com/zellij-org/zellij/issues/2256
- [无法使用鼠标调整 pane 的大小。](https://github.com/zellij-org/zellij/issues/1262)
- Alt + hjkl 会直接移动到下一个 tab 中去
- [x] https://github.com/zellij-org/zellij/issues/1760 这个问题没有解决
  - 打开屏幕的一堆横线，但是很快就被解决了
