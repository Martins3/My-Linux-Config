# 极简 Tmux 配置

其实我很长时间都是不使用 tmux 的，因为很多终端模拟器中已经包含了 Tab 和 Windows 的功能，但是使用了 tmux 之后，发现 tmux 非常灵活，尤其是在远程的 server 中使用。

## 先用起来再说
没有必要阅读 [tmux 之道](https://leanpub.com/the-tao-of-tmux/read) 这种很厚的书，会被直接劝退的。
其实很多工具，尤其是类似 tmux vim 这种定制化很强的工具，我都是建议先用着再说，遇到问题再 stackoverflow，最后综合的学习一下，
学习曲线会平缓很多。

[Oh my tmux](https://github.com/gpakosz/.tmux) 我尝试过几分钟，但是个人默认配置不够简洁，高级功能暂时用不上，所以没有深入分析。

最简单的方法就是立刻使用起来，配置可以参考本仓库的 [tmux.conf](../config/tmux.conf)。
这个脚本超级简单，而且每一个行都是有注释的。

## 默认常用操作

本配置的 `prefix` 是 `Ctrl-u`；连续按两次 `Ctrl-u` 会向 pane 内的程序发送一次 `Ctrl-u`（例如 shell 中的清行首操作）。`Ctrl-h` 原样传给 pane 内的程序。

- `prefix (` : 左右分屏（原 `%`），继承当前目录
- `prefix )` : 上下分屏（US 键位为 Shift+0），继承当前目录；原 `prefix "` 仍可用
- `prefix d` : 等价于 tmux detach
- `prefix &` : kill 当前的 window
- `prefix x` : kill 当前的 pane
- `prefix R` : 重新加载配置

## 默认不怎么常用操作
- `prefix l` : 切换到 last window
- `prefix Space` : 切换下一个 pane layout
- `prefix z` : 最大化当前的 pane
- `prefix !` : 将 pane 转换为 window
- `prefix S` : 开关同步输入（synchronize-panes）

zellij 的快捷键与这里尽量保持一致，见 [zellij.md](./zellij.md)。

## copy mode

使用 `prefix v`（或默认的 `prefix [`）进入 copy mode，按 `q` 退出。
默认使用 vim 模式

`prefix f` 可以直接进入 copy mode 并向上搜索历史输出。
鼠标拖选后松开也会复制，并留在 copy mode。

## 系统剪贴板：OSC 52

复制统一使用 tmux 原生 OSC 52，由外层终端写入系统剪贴板：

```text
tmux 选区 → tmux paste buffer + OSC 52 → 外层终端 → 系统剪贴板
```

本配置使用以下设置，不需要 tmux-yank、wl-copy 或 xclip：

```tmux
set -s set-clipboard on
bind-key -T copy-mode-vi y send -X copy-selection
bind-key -T copy-mode-vi MouseDragEnd1Pane send -X copy-selection
```

`set-clipboard on` 还允许 pane 内应用发送的 OSC 52 经过 tmux 传给终端。外层终端必须支持并允许 OSC 52 写剪贴板；当前使用的 Ghostty 已支持。SSH 到远端后，远端 tmux 也可以通过这条路径写入本地终端的剪贴板，无需远端访问本地 Wayland/X11 会话。

系统剪贴板粘贴使用终端的快捷键，通常 Linux 是 `Ctrl-Shift-v`，macOS 是 `Cmd-v`；`prefix ]` 则粘贴 tmux 自己的 paste buffer。

如果复制只能在 tmux 内粘贴，检查外层终端的 OSC 52 权限，以及 `tmux info` 输出中的 `Ms` 能力是否存在。原理和终端配置见 [tmux 官方 Clipboard 文档](https://github.com/tmux/tmux/wiki/Clipboard)。

## 插件管理

tmux-sensible 提供历史缓冲、焦点事件及 `prefix R` 等便利设置；

安装:
```sh
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

- `prefix + I`
  - Installs new plugins from GitHub or any other git repository
  - Refreshes TMUX environment
- `prefix + U`
  - updates plugin(s)
- `prefix + alt + u`
  - remove/uninstall plugins not on the plugin list

## session 管理

通过 tmuxp 创建一个 session 并且自动执行初始化命令:

例如，如下命令可以自动创建两个 window 并且分别打开对应的仓库
```sh
tmuxp load -d ./tmux-session.yaml
```

cat tmux-session.yaml
```txt
session_name: note
windows:
  - window_name: org-mode
    layout: tiled
    shell_command_before:
      - cd ~/core/org-mode
      - nvim
  - window_name: .dotfiles
    layout: tiled
    shell_command_before:
      - cd ~/core/.dotfiles
      - nvim
```
## 配合 bash 使用

创建一个 session 并且让 fio 在启动运行:
```sh
tmux new-session -d -s my_session || true
tmux new-window -d "fio test.fio"
```

## 一些技巧
给每一个 tmux pane 设置标题:
```txt
set -g pane-border-status top
set -g pane-border-format " [ ###P #T ] "
bind T command-prompt -p "Set Pane title:" "select-pane -T '%1'"
```

## tmux 的颜色

```txt
tmux 颜色主要有这几类可选：

# 基础 8 色
black red green yellow blue magenta cyan white

# 亮色
brightblack brightred brightgreen brightyellow brightblue brightmagenta brightcyan brightwhite

# 256 色
colour0 到 colour255

# 默认色
default terminal

# truecolor / RGB
#RRGGBB

你现在这个可以直接换成：

setw -g window-status-current-style fg=black,bg=brightyellow
setw -g window-status-current-style fg=white,bg=blue
setw -g window-status-current-style fg=colour16,bg=colour81
setw -g window-status-current-style fg=#111111,bg=#ffcc00

注意 tmux 文档里 256 色是英式拼写：colour81，不是 color81。

可以在终端里看 256 色编号：

for i in {0..255}; do printf "\e[48;5;%sm%3s\e[0m " "$i" "$i"; (( (i + 1) % 16 == 0 )) && printf "\n"; done

我建议不同机器用明显区分的背景色，比如：

# 本机
setw -g window-status-current-style fg=black,bg=yellow

# 生产/重要机器
setw -g window-status-current-style fg=white,bg=red

# 测试机
setw -g window-status-current-style fg=black,bg=green

# ARM 机器
setw -g window-status-current-style fg=white,bg=blue
```

```txt
控制整条 tmux status line 的底色/前景色，用：

set -g status-style fg=blue,bg=yellow

你现在这行：

setw -g window-status-current-style fg=blue,bg=yellow

只控制“当前 window 标签”的颜色，所以只会影响 window list 中当前窗口那一块。

常用分层是：

# 整条 status line 的默认颜色
set -g status-style fg=blue,bg=yellow

# 非当前 window 标签
setw -g window-status-style fg=white,bg=yellow

# 当前 window 标签
setw -g window-status-current-style fg=blue,bg=yellow

# 左右状态区如果需要单独覆盖
set -g status-left-style fg=blue,bg=yellow
set -g status-right-style fg=blue,bg=yellow

如果 status-left、status-right 或 window-status-current-format 里有 #[fg=...,bg=...]，那些内联样式会覆盖 status-style。改完后可执行：

tmux source-file ~/.tmux.conf
```

## 一些试错

1. 自动连接远程的 server 的 tmux，这样就可以一次有一次使用 ssh 创建 remote terminal 了
```sh
ssh -t user@11.22.33.44 "tmux attach || /usr/bin/tmux"
```
当然，可以将这个行为定义为你的 terminal emulator (例如 ketty 或者 wezterm)的一个快捷键。

2. tmux list-keys 用于查看已经绑定的快捷键

2. tmux 的悬浮窗口
配置参考: https://gist.github.com/LintaoAmons/22f6184b26bd5b93d8fe9f9276f50f75
```txt
bind-key -n -N 'Toggle popup window' C-h if-shell -F '#{==:#{session_name},popup}' {
    detach-client
} {
    display-popup -d "#{pane_current_path}" -xC -yC -w 60% -h 75% -E "tmux attach-session -t popup || tmux new-session -s popup"
}
```
向比 zellij 好处是可以继续多开，但是问题是这会让 switch to next session 命令完全混乱了。
其实我们希望 popup 的是一个 pane 而不是 session 的。所以最后还是靠 nvim 的悬浮窗来解决问题吧。

3. 嵌套 tmux 是一个死亡深渊，没有必要尝试。
  - 如果在本地的一个 tmux 中嵌套，tmux 会直接警告你。
  - 但是你可以在本地 tmux，然后其中一个 pane 中链接远程，然后在其中开启 tmux，这给我带来了好几个问题。
    - 以前是 prefix c 可以创建一个窗口，为了给内层 tmux 创建一个窗口，现在需要按 prefix prefix c，当然也许修改 prefix 也可以。
    - 到底是进入的外层还是内层的 tmux 的 vi mode 也是经常搞混的事情。

## 扩展
- [tmuxinator](https://github.com/tmuxinator/tmuxinator) 可以实现 kitty 的 session 的管理
- [Tmux-Tutorial](https://leimao.github.io/blog/Tmux-Tutorial/)
  - https://news.ycombinator.com/item?id=21055468
- [catppuccin 主题](https://github.com/catppuccin/tmux)

## 教程
- https://leimao.github.io/blog/Tmux-Tutorial/

<script src="https://giscus.app/client.js"
        data-repo="Martins3/My-Linux-Config"
        data-repo-id="MDEwOlJlcG9zaXRvcnkyMTUwMDkyMDU="
        data-category="General"
        data-category-id="MDE4OkRpc2N1c3Npb25DYXRlZ29yeTMyODc0NjA5"
        data-mapping="pathname"
        data-reactions-enabled="1"
        data-emit-metadata="0"
        data-input-position="bottom"
        data-theme="light"
        data-lang="en"
        crossorigin="anonymous"
        async>
</script>

本站所有文章转发 **CSDN** 将按侵权追究法律责任，其它情况随意。
