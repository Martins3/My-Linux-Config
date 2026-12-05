# Mac

## 我的确尝试用过

不得不承认，Mac 有一些优点的:

- 使用 ARM 指令集，我感觉 x86
  为了兼容历史，指令集太恶心了，难学，难用，难以实现。（2025-12-23 更新，是我年轻了，arm 也不容易，手册一万多页）
- 续航时间长，去公司上班实际上是可以不用带充电器的，也就是大约 10
  小时，而小米的笔记本最多只有 4 ~ 5 小时。
- 安装 Slack ，WeChat 非常容易。

还有一些优点，但是对于我没有什么意义:

- 性能更好，编译更快，但是我主要编译 Linux 和
  QEMU，前者编译不出来，后者编译的选项有问题，而且在 server 上编译速度更快。
- 屏幕是 4k 的，但是屏幕太小了，不连外接显示器没法用。

但是也存在很多问题或者我难以习惯的地方:

- 合上盖子，必须插上电源。
- 无线鼠标，和无线键盘非常卡，几乎没有办法用[^1][^2]，我花了 20 块钱买了一个有线的鼠标。
- 没有原生的 nfs 支持，所以没有 sshfs，我只好使用 syncthing 来同步。
- Ctrl Win Alt 键的重新定义，目前只会在外接键盘上使用电脑。

## 价格昂贵

在 2024 年，Apple 居然还在售卖 8G 内存 + 256 SSD 的笔记本电脑，并且说得益于
MacOS 和统一内存，8G 内存可以当作 16G 内存使用。 但是你要知道，1w
的价位，你很容易地可以购买到 64G 内存 + 2T 固态 + 13900HX 。不得不说，Only Apple
can do 。


太可恶了:
https://github.com/flameshot-org/homebrew-flameshot

## 难以个性化

似乎 Apple 从 iPhone 的成功中得到一个经验，那就是用户不知道自己想要什么。
现在其将这种想法放到其他的产品，认为用户不知道如何使用电脑，按照它的方式去使用就好了。

Apple 想要构建一个封闭的生态，他在在这个生态是神一样的存在，让其他厂商连喝汤的机会都没有。
对此，我想说，得道多助，失道寡助。 相似的，还有一个公司，叫做英伟达，虽然英伟达的确如日中天。

由于在社交媒体上见过太多鼓吹 Mac 的人，以至于 Mac 的用户已经给我留下了一个刻板印象: 精致，干净但是缺乏对于问题的深入理解的乖宝宝。

## 无法玩游戏

[^2]: 不过对于 Apple 的鼠标应该是没有问题的，那将是另外的一笔巨款。
[^3]: https://stackoverflow.com/questions/52801814/this-syntax-requires-an-imported-helper-but-module-tslib-cannot-be-found-wit

## 折腾过的地方

### bash 版本过低
https://github.com/jitterbit/get-changed-files/issues/15

例如 mapfile 之类的功能不存在:
```txt
brew install bash
```

### 获取 ip addr
- 打开 https://superuser.com/questions/104929/how-do-you-run-a-ssh-server-on-mac-os-x
- https://www.hellotech.com/guide/for/how-to-find-ip-address-on-mac

### 安装 nerdfont
- https://gist.github.com/davidteren/898f2dcccd42d9f8680ec69a3a5d350e

### 安装 Linux 虚拟机
虽然各种发行版的 server 版本都可以安装，但是只有 Ubuntu 桌面版支持的比较好 [^4]

首先安装 Ubuntu Server，然后手动安装桌面环境:
```sh
sudo apt update && sudo apt upgrade
sudo apt install ubuntu-desktop
```

### 目前为未解决的问题
- 应该是环境变量的问题，kitty 必须从 iterm 中启动， 可以使用 open $(which kitty) 来测试
- kitty 中文渲染不正常，可以确认不是软件的问题，因为插上外接显示器之后，字体就渲染不正常了。
- 暂时没有安装上 nixpkgs；


### 使用 kitty 作为 terminal 是更好的
https://unix.stackexchange.com/questions/500072/how-do-i-copy-and-paste-with-kitty

因为 kitty 可以自动处理掉 copy and paste 的问题

### 快捷键修改

#### 三个关键修饰键的修改
当前用下方的 `hidutil` 脚本交换 Option 与 Command 的位置。
在通常按键映射下，Windows 键盘的 Win 键因此作为 Option，Alt 键作为 Command；
Mac 键盘则是原 Command 键作为 Option，原 Option 键作为 Command。
Command+C / Command+V 仍可复制粘贴；另通过下方 Hammerspoon 配置提供 Linux 风格快捷键。

Fn（地球键）通过同一脚本映射为左 Control，方便用左手掌按下。
原 Control 键仍可正常使用；Fn 原有的地球键和功能键组合行为会被替代。

#### Linux 风格复制粘贴

Hammerspoon 将普通应用中的 `Ctrl+C / Ctrl+V / Ctrl+X / Ctrl+F`
转为对应的 `Command+C / Command+V / Command+X / Command+F`，用于复制、粘贴、剪切、查找。
另外，在微信和 Microsoft Outlook 中将 `Ctrl+W` 转为 `Command+W`，关闭当前窗口。
Edge 的 `Ctrl+W` 由 `scripts/macos-edge-shortcuts.sh` 配置的原生 App Shortcuts
直接关闭当前标签页（最后一个标签页关闭时通常关闭窗口）。可运行该脚本的 `check`
查看配置，或运行 `apply` 后完全退出并重新打开 Edge 以应用配置。
Hammerspoon 不转换 Edge 的 `Ctrl+W`：原生“Close Tab”已绑定 `Ctrl+W`，
再次转换成 `Command+W` 会导致关闭标签页快捷键失效。其他应用的 `Ctrl+W` 保持原样。
不交换整个 Control 与 Command，也不影响 `Ctrl+L` 或桌面切换。
Ghostty、Terminal、iTerm2、kitty、Alacritty、WezTerm 排除在这个映射之外，
保留终端的 Control 按键语义。

VS Code 的 `Ctrl+C` / `Ctrl+V` 均由 Hammerspoon 原样传递：Neovim 使用原有的模式控制
（例如普通模式下 `Ctrl+V` 进入块选择），集成终端保留中断程序和字面输入的语义。
复制粘贴通过 `vscode/keybindings.json` 配置为 `Ctrl+Shift+C` / `Ctrl+Shift+V`，
也可使用 `Command+C` / `Command+V`。

VS Code 的 `Ctrl+F` 也原样传递，文件普通模式交给 Neovim 向下翻页；文件内搜索使用 `/` 或 `Command+F`。

Ghostty 配置显式绑定 `Ctrl+Shift+C / Ctrl+Shift+V` 为复制、粘贴，
`Ctrl+C` 仍用于中断当前前台命令，`Ctrl+V` 保留终端原有语义。
其他终端需要在各自配置中设置复制粘贴快捷键。
编辑器内置终端不属于独立终端应用；若使用它，需要另外处理对应应用的映射。

VS Code 合并原生窗口标签后，`Alt+1…9` 按标签栏从左到右选择项目窗口，`Alt+0` 选择第 10 个，不存在的编号不操作。`Ctrl+J` 切到右侧下一个项目标签，`Ctrl+K` 切到左侧上一个，首尾循环；编辑器、文件树、Codex 和集成终端均可使用，因此 VS Code 内这两个键优先用于切换项目。Hammerspoon 使用 `hs.window:focusTab`，只拦截 VS Code 前台的这组按键，其他应用仍使用原有键位。Alt 是逻辑 Option；在当前交换配置下，与 tmux 的 Alt+数字使用相同的实体键位置。

`config/hammerspoon/vscode-tab-numbers.lua` 在原生项目标签右侧叠加编号，与 `focusTab` 读取同一组 `AXTabs`，第 10 个显示 `0`。仅在 VS Code 前台显示，每 250 ms 更新位置；关闭、合并或调整标签顺序后自动更新。编号不接收鼠标事件，拖动期间暂时隐藏，切到其他应用后移除。编号不修改窗口标题或项目设置；超过第 10 个仍显示位置，但没有对应的 Alt 单数字快捷键。原生标签隐藏或溢出且没有可用位置时不绘制。修改后重载 Hammerspoon。

VS Code 新建窗口（`clab`、远端终端 `code -n`、Open Recent 中 `Cmd+Enter`）后，Hammerspoon 自动执行 **Window → Merge All Windows**，新项目并入原生标签，可直接用 `Alt+数字` 切换。代价是 **Move Tab to New Window** 移出的标签也会被合并回去。

可运行 `nvim --headless -u NONE -l config/hammerspoon/check-vscode-tab-numbers.lua` 验证编号与标签顺序、关闭、溢出和前台切换；这项检查使用接口替身，实际显示仍应在 macOS 标签栏确认。

修改后，在 Hammerspoon 菜单选择 Reload Config，并从 Ghostty 菜单重新加载配置。
Hammerspoon 需要辅助功能权限，并应启用登录时启动。

#### 豆包输入法的 Ctrl+H 退格

选用豆包输入源（`com.bytedance.inputmethod.doubaoime.pinyin`）时，Hammerspoon
将不带其他修饰键的 `Ctrl+H` 转为普通退格键，中文组词尚未上屏时可逐次删除拼音，
行为与直接按退格键一致。映射同样覆盖终端和 VS Code，支持长按重复删除。
这是按输入源启用的映射，因此没有候选词或在豆包内切到英文时也执行退格，
浏览器的历史记录改用 `Ctrl+Shift+H`，避免与退格冲突。切换到其他输入源后恢复原来的快捷键。
配置位于 `config/hammerspoon/init.lua`，修改后重载 Hammerspoon 生效。

#### Edge 与 Firefox 的统一快捷键

两个浏览器共用以下快捷键适配：

| 快捷键 | 操作 |
| --- | --- |
| `Ctrl+C / V / X / F` | 复制、粘贴、剪切、查找 |
| `Ctrl+Shift+C / V` | 复制、粘贴（转为 `Command+C / V`） |
| `Ctrl+T` | 新建标签页 |
| `Ctrl+W` | 关闭标签页 |
| `Ctrl+R` | 刷新页面 |
| `Ctrl+Shift+T` | 重新打开关闭的标签页 |
| `Ctrl+S` | 保存网页 |
| `Ctrl+Shift+H` | 显示历史记录 |
| `Ctrl+鼠标左键` | 在新标签页打开链接 |
| `Ctrl+滚轮向上 / 向下` | 缩小 / 放大网页 |

Firefox 的标签页快捷键及两个浏览器的 `Ctrl+S` 由 Hammerspoon 转为对应的 Command 快捷键。
`Ctrl+Shift+H` 在 Edge 中转为 `Command+Y`，在 Firefox 中转为 `Command+Shift+H`，打开历史记录。
`Ctrl+H` 不再映射为历史记录；选用豆包输入源时执行上文的退格映射。
Edge 的 `Ctrl+T / W / R / Shift+T` 仍由前述原生 App Shortcuts 提供。
这里统一的是表中的快捷键；浏览器各自的其他快捷键保留原样。
`Ctrl+L` 在两个浏览器中仍用于全局窗口切换。

#### Edge、Firefox 与 VS Code 中使用 Ctrl 点击链接

Hammerspoon 在 Microsoft Edge 或 Firefox 前台时，将 `Ctrl+鼠标左键` 转为 `Command+鼠标左键`，
用于在新标签页打开链接；`Ctrl+Shift+鼠标左键` 对应 `Command+Shift+鼠标左键`。
VS Code 使用相同的左键映射，支持打开链接和跳转定义，并将 Ctrl 悬停的鼠标移动事件转为 Command 悬停。
映射覆盖鼠标按下、拖动和释放，保留 Shift；原来的 Command 点击仍可使用。
这三个应用中原来的 `Ctrl+左键` 上下文菜单操作因此被替代，需要菜单时使用鼠标右键。

配置源文件为 `config/hammerspoon/init.lua`，`~/.hammerspoon` 由
`scripts/macos-workspaces.sh` 链接到该目录。修改后在 Hammerspoon 菜单选择 Reload Config。
验证时，分别在 Edge 和 Firefox 打开任意带链接的页面，按住 Ctrl 左键点击链接，确认新标签页打开；
在 VS Code 中按住 Ctrl 移到链接或代码符号上并点击，确认链接打开或跳转定义；再检查 Command 点击、普通左键和右键菜单正常。

#### Edge 与 Firefox 中使用 Ctrl 滚轮缩放网页

Hammerspoon 在 Microsoft Edge 或 Firefox 前台时，将 `Ctrl+滚轮向上` 转为缩小网页，
`Ctrl+滚轮向下` 转为放大网页，调用浏览器的 `Command+- / Command+=` 快捷键。
普通滚动和其他应用不受影响；连续滚动设备限制缩放频率，并忽略惯性滚动。
按 `Command+0` 可恢复 100% 缩放。

配置同样位于 `config/hammerspoon/init.lua`，修改后在 Hammerspoon 菜单选择 Reload Config。
更改系统“自然滚动”设置后也需重新加载，以更新滚轮方向。
验证时按住 Ctrl 上下滚动，确认浏览器菜单中的页面缩放比例变化，松开 Ctrl 后恢复普通滚动。
如果启用了 macOS「辅助功能 → 缩放 → 使用滚动手势配合修饰键来缩放」，
请将其修饰键设为其他键或关闭该选项，避免 Ctrl 滚轮同时触发屏幕缩放。

#### 鼠标与触控板分别设置滚动方向

macOS 的「自然滚动」开关同时作用于触控板和鼠标，系统设置无法分开配置。
做法是系统保持「自然滚动」开启（触控板使用自然方向），
再用 [LinearMouse](https://github.com/linearmouse/linearmouse) 只反转鼠标滚轮方向：

```sh
brew install --cask linearmouse
```

配置源文件为 `config/linearmouse/linearmouse.json`：对 `category` 为 `mouse` 的设备
反转垂直和水平滚动，触控板不匹配该条件，不受影响。
LinearMouse 读取 `~/Library/Application Support/linearmouse/linearmouse.json`，
由 `scripts/macos-workspaces.sh` 的 `apply` 链接到该文件，`check` 检查链接。
LinearMouse 在图形界面中保存设置时会解析软链接，直接写回 dotfiles 中的源文件，链接不会被替换。
配置不支持注释（不支持 JSON5）。

首次启动需在「系统设置 → 隐私与安全性 → 辅助功能」中授权 LinearMouse，
并在其设置中启用 Start at login。
验证时分别用鼠标和触控板在同一页面滚动，确认两者都符合预期方向。

LinearMouse 在 HID 层的 event tap 中反转鼠标滚轮，早于 Hammerspoon 的 event tap，
且不给反转后的事件打标记，因此上文 Ctrl 滚轮缩放收到的鼠标滚动方向已被反转。
安装 LinearMouse 后实测 Edge 和 Firefox 中鼠标 Ctrl 滚轮缩放方向变反。
现在 `init.lua` 用 `mouseWheelReversed = true` 标记这一点，并按滚动阶段区分设备：
触控板手势事件带 `scrollWheelEventScrollPhase`，普通鼠标滚轮为 0，
只对后者在系统「自然滚动」的基础上再反转一次方向。
若停用 LinearMouse 或取消其鼠标反转，把 `mouseWheelReversed` 改为 `false`。
Magic Mouse 这类触摸表面鼠标同样带滚动阶段，会被当作触控板处理。

#### 加快按键重复

`~/.dotfiles/scripts/macos-keymap.sh` 还把按键重复间隔设为约 33 毫秒，
按住约 200 毫秒后开始重复。脚本同时保存 macOS 偏好并立即更新当前键盘服务；
可通过下方 LaunchAgent 在登录时自动运行。若要按个人手感微调，也可以在「系统设置 → 键盘」中调整
「按键重复速率」和「重复前延迟」。

#### 交换 Caps/Esc 和 Option/Command

当前 Mac 使用 `~/.dotfiles/scripts/macos-keymap.sh` 将 Caps Lock 与 Escape 双向对调，
左侧 Option 与 Command 双向交换；右侧实体 Option 键直接打开 Mission Control，
右侧原 Command 位置仍为 Option（终端内的 Alt），Fn 映射为左 Control。
它通过 `hidutil` 设置，重启会清空映射。安装登录时自动恢复的 LaunchAgent（同时立即应用）：

```sh
~/.dotfiles/scripts/macos-keymap.sh --install
```

LaunchAgent 源文件位于 `config/launchagents/local.dotfiles.keymap.plist`，
链接到 `~/Library/LaunchAgents/`。若外接键盘重新连接后映射失效，
可运行 `~/.dotfiles/scripts/macos-keymap.sh` 手动恢复。
https://stackoverflow.com/a/40254864

#### Ghostty 中使用 Alt 切换 tmux 窗口

`~/.config/ghostty/config` 启用了 `macos-option-as-alt = true`，
让 macOS 的 Option 键在终端内作为 Alt/Meta 发送。
`~/.tmux.conf` 已设置 `M-1` 至 `M-9` 切换 tmux 窗口 1 至 9。
修改配置后，从菜单栏的「Ghostty → Quit Ghostty」完整退出并重新打开，
再在 tmux 中测试交换后位于原 Command 位置的 `Option+1` 至 `Option+9`。
只关闭窗口不一定会退出 Ghostty 进程。

#### 四个桌面与窗口切换

- 桌面 1：Microsoft Edge、Ghostty。
- 桌面 2：Microsoft Outlook、Slack。
- 桌面 3、4：按需要放置其他应用。

在调度中心（Mission Control，右 Option 或 `Ctrl+↑`）顶部点击 `+`，直到有四个普通桌面。
在「系统设置 → 键盘 → 键盘快捷键 → 调度中心（Mission Control）」中展开列表，
启用「切换到桌面 1 / 2 / 3 / 4」（Switch to Desktop 1 / 2 / 3 / 4），
分别设置为 `Ctrl+1 / 2 / 3 / 4`。新增桌面后若列表尚未显示对应项目，
关闭并重新打开键盘快捷键设置。
在「系统设置 → 桌面与程序坞 → 调度中心」中关闭
「根据最近使用情况自动重新排列空间」，使桌面编号固定。
进入对应桌面后，右键点击应用在 Dock 中的图标，选择
「选项 → 分配给 → 此桌面」。

dotfiles 中的 `scripts/macos-workspaces.sh` 提供重复设置与检查：

```sh
~/.dotfiles/scripts/macos-workspaces.sh check
~/.dotfiles/scripts/macos-workspaces.sh apply
```

`check` 读取已保存的系统快捷键、桌面自动排序偏好，以及 Hammerspoon 配置链接。
`apply` 创建缺失的 Hammerspoon 配置链接，保存 `Ctrl+1` 至 `Ctrl+4` 为 macOS 原生桌面快捷键，
并关闭桌面自动排序。它不会自动创建桌面；先在调度中心创建四个桌面。
系统偏好文件有时晚于当前会话更新，因此 `check` 的结果还需结合实际按键测试；
若快捷键设置后无反应，先确认上述四项已勾选，再注销并重新登录。

使用 `~/.dotfiles/config/hammerspoon/init.lua` 将 `Ctrl+L` 绑定为无弹窗窗口切换。
每次按键只枚举当前焦点 Space 中可见的普通窗口，按窗口顺序循环；
切换到其他桌面后只枚举该桌面的窗口。Hammerspoon 首次运行需要授予辅助功能权限，
并启用登录时启动。该全局快捷键会占用终端等应用原有的 `Ctrl+L`。
桌面切换由 macOS 原生快捷键处理，Hammerspoon 只处理当前桌面内的窗口轮换。

2026-10-30 排查确认：`hs.window.filter.defaultCurrentSpace` 曾将当前桌面中
可见的 Ghostty 窗口误判为不在当前 Space，日志为
`REJECT Ghostty (wnd 214): override filter [currentSpace]`；同时
`hs.spaces.windowsForSpace` 和 `hs.window.allWindows()` 均能查到该窗口。
过滤结果不足两个窗口时，Ctrl+L 会直接返回，看起来像快捷键失效。
现改为按键时用 `hs.window.orderedWindows()` 查询实际可见窗口，
再与 `hs.spaces.windowsForSpace` 的窗口 ID 取交集，保留普通窗口，
不再依赖窗口过滤器的 Space 缓存。首次按键按窗口前后顺序建立轮换顺序。
该证据确认了窗口漏筛问题，尚不能证明睡眠是触发原因。

之前我用的
https://github.com/ianyh/Amethyst ，效果不好，这次算是解决的效果很好
就是这样了，暂时不需要其他的东西了

## 配置
- 减弱动态效果

- 似乎打开前台任务可以解决 ctrl l 失效的问题

## 安装 nix

[^4]: https://askubuntu.com/questions/1405124/install-ubuntu-desktop-22-04-arm64-on-macos-apple-silicon-m1-pro-max-in-parall
[^5]: https://github.com/noah-nuebling/mac-mouse-fix

## 向日葵无法启动
sunlogin
https://yanyunfeng.com/article/8

此外，这个人的 blog 也挺有意思的

## 暂时无法解决的问题
1. suspend 之后，快捷键消失

### Hammerspoon Reload Config 卡顿（2026-10-29 发现，2026-11-24 已解决）

现象：从 Hammerspoon 菜单执行 Reload Config（与 `hs.reload()` 相同）时，会卡住很长时间。
2026-11-24 实测每次约 13.7 秒，Console 停在 `Loading extensions: window.filter`
之后；偶尔只需约 1 秒。

原因：`config/hammerspoon/init.lua` 中 VS Code 新窗口自动合并原来使用
`hs.window.filter.new(false):setAppFilter("Code", ...):subscribe(...)`。
即使过滤器只关心 VS Code，订阅后 `hs.window.filter` 也会启动全局监听，
对每个运行中的应用调用 `startAppWatcher()`（Hammerspoon 自带的 `window_filter.lua`）。
该函数只跳过 `kind() < 0` 的后台进程，其余进程都要执行
`axuielement.applicationElement(app):attributeNames()` 这一 AX 调用。
QQ 音乐的 9 个 `com.apple.WebKit.WebContent` 子进程（名称为“QQ音乐”网页内容）`kind()` 为 0，
且不响应 AX，每个调用约 1.5 秒后超时，合计约 13.5 秒。
这些进程有时能响应，这就是偶尔很快的原因。

证据：

- 逐个计时 `attributeNames()`：这 9 个进程每次都是 1500 ms 左右，其余进程在 1 ms 量级。
- 重载期间对 Hammerspoon 执行 `sample`：主线程约 10004 个采样中有 9888 个位于
  `axuielement_getAttributeNames → AXUIElementCopyAttributeNames`。

处理：去掉 `hs.window.filter`，改为只给 VS Code 挂 `app:newWatcher` 监听 `windowCreated`，
用 `hs.application.watcher` 处理 VS Code 的启动和退出。需注意两点：

- VS Code 刚启动时挂上的 AX observer 收不到事件（实测启动 1 秒后挂上仍然无效），
  因此等到 `app:focusedWindow()` 出现再挂，与 `hs.window.filter` 的做法一致。
- 恢复会话打开的窗口早于 observer 出现，挂上后先执行一次 Merge All Windows。

修改后重载耗时约 0.16 秒（VS Code 运行与否均如此）。验证了重载后新建窗口、
VS Code 重新启动后恢复的窗口及新建窗口均会合并，`check-vscode-tab-numbers.lua` 通过。
今后若新增 `hs.window.filter` 的使用，重载会重新变慢；需要窗口事件时优先只监听目标应用。

### 非终端环境中 `hs -c` 不返回（2026-11-24 已查明）

现象：在 Claude Code 等代理的 Bash 工具中执行 `hs -c 'hs.reload()'`，
命令一直不返回；`hs -t 2 -c 'return 1'` 同样卡住，`-t` 超时也不起作用。
在终端中手动执行没有这个问题。

原因：`hs` 在 stdin 不是终端时按管道模式处理，先执行 `-c` 的命令，
再从 stdin 读取要执行的代码，直到 EOF（见 `hs -h` 中 `-c` 的说明）。
代理的 Bash 工具中 stdin 是一个不会关闭的 unix socket，`hs` 因此一直阻塞在读取上。
`sample` 卡住的进程，主线程停在 `main → fread → read`。
`-t` 只限制与 Hammerspoon 之间消息收发的超时，不限制读取 stdin。
这不是 Hammerspoon 重载的问题：相同环境中重定向 stdin 后，命令立即返回。

| 调用方式 | 结果 |
| --- | --- |
| `hs -c 'return 1'`（继承 unix socket stdin） | 卡住 |
| `hs -c 'return 1' </dev/null` | 立即返回 |
| `echo \| hs -c 'return 1'` | 立即返回 |

做法：在脚本或代理中调用 `hs` 时显式提供 stdin：

```sh
hs -c 'hs.reload()' </dev/null
```

重载期间 Hammerspoon 的消息端口会失效，此时 `hs` 输出
`message port was invalidated` 等传输错误并以非零状态退出，属于正常现象。
重载完成前的其他 `hs` 调用会报 `can't access Hammerspoon message port`，
可循环执行 `hs -t 2 -c 'return 1' </dev/null` 直到成功，以确认重载完成。

### LinearMouse 与 Logi Tune 冲突导致 MX Master 3S 滚轮失效（2026-12-05 已查明）

现象：运行 LinearMouse（v0.13.0）期间，蓝牙连接的 Logitech MX Master 3S B（VID `0x046D`、PID `0xB035`）滑轮完全无响应；退出 LinearMouse 后（无需重启鼠标）滚轮立刻恢复。

原因：

- `LogiTuneAgent` 通过 BLE GATT 私有特征 `00010001-0000-1000-8000-011F2000046D`（handle `0x0044`/`0x0045`）将 MX Master 3S 的 HiRes 滚轮设为 HID++ 软件接管模式（日志：`Set Scroll Wheel reporting to: ON`）。在该模式下，滚轮不再发标准 HID 滚轮报告，只发 HID++ 通知包（`ReportID = 0x11`），由 `LogiTuneAgent` 收到后再调用 `CGEventPost` 注入滚轮事件。
- LinearMouse 0.13.0 启动时会通过 `IOHIDDeviceSetReport` 向鼠标 HID++ 输出通道（handle `0x0030`）发送电量查询，同时 `GATTBatteryMonitor` 通过 `CoreBluetooth` 连接同一个 BLE 外设，干扰了 `LogiTuneAgent` 的事件注入链路。

证据：

- 实测在 LinearMouse 运行期间滚动滑轮，IOKit 层抓到 25 条 `ReportID = 0x11` 的罗技 HID++ 滚轮报告（`11 ff 0f 00 ...`），但系统 `cghidEventTap` 和 `cgSessionEventTap` 均收到 0 条 `scrollWheel` 事件；Hammerspoon 的 `scrollWheel` event tap 从 LinearMouse 启动时刻起再未收到过任何滚轮事件。
- 此前 2026-11-30 的排查中，LinearMouse 的 HID 级全局键盘 event tap 也与 Ghostty + 豆包输入法偶发 3 秒吞键卡顿强相关（退出 LinearMouse 后卡顿归零）。

处理：

- 停用 LinearMouse，直接在 Logi Tune 中为 MX Master 3S 开启滚轮方向反转（`LogiTuneBackEndLogs.log` 确认：`Set HiRes Wheel reporting to: ON, inversion: ON`），触控板仍保持 macOS「自然滚动」。
- `config/hammerspoon/init.lua` 中的 `mouseWheelReversed = true` 继续保持 `true`（MX Master 3S 滚轮方向仍已反转）。
- 第二只 VGN 鼠标的说明：VGN / ATK 官方驱动（V HUB 桌面版及网页版 `hub.atk.pro`）不提供硬件级滚轮反转选项，且桌面端仅支持 Windows、网页版不支持蓝牙。若后续同时使用 VGN 鼠标并需要单独反转滚轮，可在 `config/hammerspoon/init.lua` 中只监听 `scrollWheel` 反转非罗技鼠标（跳过带 `scrollWheelEventScrollPhase` 的触控板事件，并排除 MX Master 3S / `LogiTuneAgent` 注入的事件以免二次反转），避免重新引入 LinearMouse。

## 没想到 logic tune 是救星，蓝牙鼠标还是不错的
将加速度调低， 用起来很丝滑了，

## macos 的结果

这是 macOS 和 Windows 一个很明显的设计差异：macOS 把“窗口”和“应用程序”当作两件事。

在 Windows 中，关掉最后一个窗口，通常就退出程序了；而在 macOS 中，点左上角红色的 × 通常只是关闭这个窗口，应用仍在运行，可以继续从顶部菜单栏操作，或者重新打开窗口。不过部分应用也会在最后一个窗口关闭后退出。

你提到的右上角 menu bar，更接近 Windows 的“系统托盘”，主要给同步工具、输入法、后台服务等放状态图标。应用关闭窗口后，不会自动转移到那里。 Dock 同时承担了 Windows“任务栏”和“固定快捷方式”的作用。

可以这样理解这个东西:

| 你想做什么             | macOS 操作                 |
| ---------------------- | -------------------------- |
| 关闭当前窗口           | ⌘ W，或点击红色 ×          |
| 完全退出应用           | ⌘ Q，或顶部“应用名 → 退出” |
| 暂时隐藏应用的所有窗口 | ⌘ H                        |
| 把窗口最小化到 Dock    | ⌘ M，或点击黄色 −          |

从 Windows 迁移过来，最实用的习惯就是：不用这个窗口了按 ⌘ W，不用这个程序了按 ⌘ Q。

## 2026-10-29 为什么我感觉现在可以讲 cmd 的所有的功能全部都移动到 ctrl 中去

但是其实没必要，我一共就使用几个键而已

## 使用指纹来代替密码
 已通过 Homebrew 安装 pam-reattach 1.3，模块文件已确认存在。

  还差配置一步，需要管理员密码，我这里无法代输。请在终端执行：

  printf '%s\n' \
    'auth optional /opt/homebrew/lib/pam/pam_reattach.so' \
    'auth sufficient pam_tid.so' |
    sudo tee /etc/pam.d/sudo_local

  这一步仍需输入密码。随后在 tmux 内分别执行，测试指纹验证：

  sudo -k
  sudo -v

## 内存不够啊

devtech

• 看了你当前这台 24 GB 内存的 Mac，主要是 Edge、VS Code，加上一批常驻应用共同占用，没有看到某个单独进程异常巨大。

  按应用合并所有子进程后，排名如下：

   应用                              内存占用约    进程数
  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  ━━━━━━━━━━━━  ━━━━━━━━
   Microsoft Edge                        6.5 GB        58
  ────────────────────────────────  ────────────  ────────
   VS Code                               3.4 GB        25
  ────────────────────────────────  ────────────  ────────
   微信                                  1.6 GB        14
  ────────────────────────────────  ────────────  ────────
   Microsoft Teams                       960 MB        13
  ────────────────────────────────  ────────────  ────────
   Slack                                 900 MB         8
  ────────────────────────────────  ────────────  ────────
   Microsoft Defender                    830 MB         7
  ────────────────────────────────  ────────────  ────────
   WindowServer（桌面和窗口显示）        760 MB         1
  ────────────────────────────────  ────────────  ────────
   Glean                                 700 MB        10
  ────────────────────────────────  ────────────  ────────
   Outlook                               695 MB         1
  ────────────────────────────────  ────────────  ────────
   QQ 音乐                               636 MB         1
  ────────────────────────────────  ────────────  ────────
   Logi Tune                             590 MB        14

  表中使用进程内存统计口径，包含被压缩部分，不能直接相加当成实际占用的物理内存。

  具体看：

  • Edge 是最大头：58 个进程不等于 58 个标签页，其中几个页面渲染进程各占约 300–450 MB，累计起来很多。
  • VS Code 排第二：两个界面渲染进程合计约 1 GB，多个插件相关进程各占数百 MB，GPU 进程约 406 MB。
  • 常驻应用叠加明显：微信、Teams、Slack、Glean、Outlook、QQ 音乐同时运行，每个都不算特别夸张，但合计相当可观。

  系统目前显示：

  • 物理内存已用约 23 GB。
  • 其中约 7 GB 用于内存压缩，约 2.9 GB 是系统不可换出的内存；这两项已包含在已用内存里。
  • 另有约 3.3 GB 交换空间在磁盘上。
  • 当前内存压力正常，短时采样没有新增交换读写，所以“几乎没有空闲内存”暂时不代表正在严重卡顿。

  优先收缩 Edge 标签页和扩展，其次关闭不用的 VS Code 窗口，再退出暂时不用的通讯、音乐和外设应用，收益最大。 单次快照还不能判断是否有内存泄漏；
  目前更像是应用开得多、后台状态积累。此次只做了检查，没有结束进程或修改配置。
