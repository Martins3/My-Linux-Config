说几个 vscode 的优点
1. port forwared ，对于 server 在远程的网页开发而言，这个太好了
2. remote :
3. container browser : 基本上可以替代
4. source control : 我在 nvim 的时代无法搞明白

不好的:
1. 文件类型有限展示，这个我真的有点难以习惯，我的很多目录都是
相同名称的文件


## mac 上阅读 sglang 的代码

原来都是这么简单啊:

 核心是：Pylance 通过静态分析完成跳转，不需要启动 SGLang，也不需要执行它的 import。

  我做了三件事：

  1. 告诉 Pylance 源码在哪。
     仓库里的包实际位于 python/sglang，因此在工作区配置中加入：

     "python.analysis.extraPaths": ["${workspaceFolder}/python"]

     这样，from sglang.srt... import ScheduleBatch 就能映射到当前仓库中的文件。

  2. 给第三方依赖准备本地源码。
     创建 Python 3.12 的 .venv，安装 mac 版本的 PyTorch、Transformers 等依赖，并让 VS Code 使用这个解释器。Pylance 就能从 .venv 的 site-packages 读取它们的源码和类型信息。主
     要依赖版本也对齐了仓库要求。

  3. 启用索引和类型推断。
     开启 Pylance 索引及 useLibraryCodeForTypes，帮助它沿着导入、类型标注和继承关系找到定义。typeCheckingMode: off 只是关闭额外的类型检查报错，跳转仍然可用。

  例如，在 Llama 模型中对 nn.Module 跳转，会进入 .venv 中的 PyTorch 源码；对 RadixAttention 跳转，则进入当前仓库。

  最后，我通过独立 VS Code 测试窗口调用真正的“跳到定义”功能，核对了这两类跳转的目标文件。


## 这个到时候再看看吧
要载入磁盘上 agent 修改后的版本：

1. 在 Compare 中，左侧是磁盘内容，右侧是编辑器未保存的内容。
2. 按 Cmd+Shift+P，搜索并执行 File: Revert File（还原文件），如有确认则选择还原。
3. 编辑器会丢弃当前未保存的修改，载入磁盘版本，之后正常编辑即可。官方说明

   (https://code.visualstudio.com/docs/editing/getting-started/tips-and-tricks#_preventing-dirty-writes)

你的配置隐藏了编辑器工具栏，所以用命令面板更方便。不要选 Overwrite，它会把右侧内容写
回磁盘，覆盖 agent 的修改。

## 这个功能居然默认无法关闭掉了
https://github.com/nvim-focus/focus.nvim
我不喜欢这个功能

## 文件搜索的历史中包含了最近删除的文件
,f / ⌘P 的问题:

你当前的 配置 (vscode/settings.json:123) 已是：

"search.quickOpen.includeHistory": false

输入文件名后会排除历史候选，包括已删除文件；但也会排除有效历史。空输入时仍显示最近记录，这是 VS Code 原生逻辑
(https://github.com/microsoft/vscode/blob/main/src/vs/workbench/contrib/search/browser/anythingQuickAccess.ts)。

因此，这项设置只是绕过问题，不能实现“保留有效历史、自动过滤已删除文件”。本次没有修改配置。

## 从 nvim 到 vscode 的切换算不算是一个工具的进一步的收敛呢?
如果没有 ai ，基本上不可能实现从 vim 到 vscode 的转换的，
但是现在确可以在短短数周做出来转换，以至于我不太能区分他们了

## AWS ARM64 上的 VS Code Python attach 调试

在 AWS 的 `aarch64` 节点上，Python Debugger `2026.6.0` 按 PID 附加时报 `Attach to PID failed`。
微软官方 `linux-arm64` VSIX 里唯一的 Linux PID 注入库是 `attach_linux_amd64.so`，它是 x86-64 ELF，SHA-256 与远端安装的文件一致。
debugpy 找不到匹配 `aarch64` 的库时，回退到这一个文件。同版本重装会拿到相同的库。 [官方 ARM64 安装包](https://ms-python.gallery.vsassets.io/_apis/public/gallery/publisher/ms-python/extension/debugpy/2026.6.0/assetbyname/Microsoft.VisualStudio.Services.VSIXPackage?targetPlatform=linux-arm64) [debugpy 的库选择逻辑](https://github.com/microsoft/debugpy/blob/main/src/debugpy/_vendored/pydevd/pydevd_attach_to_process/add_code_to_python_process.py)

所以，意思是 vscode 根本就不能正常的在 arm 环境调试吗？

## AWS Remote SSH 集成终端回退到 csh

在 AWS CMH 的 GB300 节点上，起初把 VS Code 远端默认 profile 从 `Bash (AWS)` 改成了 `zsh (cpkg)`。配置已写入，SSH 下单独运行 Zsh 5.9.2 也成功，但 VS Code 新开的终端实际启动的是账户的默认 shell `/bin/csh`。单独运行 Zsh 只验证了可执行文件，检查 VS Code 终端进程才看到它回退到了系统 shell。 [VS Code 的终端 profile 解析](https://github.com/microsoft/vscode/blob/69047191fc427f2f92828279aae1d90d8eeda7ab/src/vs/workbench/contrib/terminal/browser/terminalProfileResolverService.ts)

在 AWS 窗口用 **Preferences: Open Remote Settings (JSON)** 打开 `~/.vscode-server/data/Machine/settings.json`，保留 `zsh (cpkg)` 为默认 profile，把它原来的 `${env:HOME}/.pixi.aarch64/bin/zsh` 换成绝对路径。已有的其他 profile 可以保留。

```json
{
  "terminal.integrated.profiles.linux": {
    "zsh (cpkg)": {
      "path": "/home/xueshih/.pixi.aarch64/bin/zsh",
      "args": ["-l"]
    }
  },
  "terminal.integrated.defaultProfile.linux": "zsh (cpkg)"
}
```

这次从 `nvl72d199-T03` 写入配置，同一作业的四台计算节点共用 NFS 家目录，逐台确认读到的是同一份设置。改成绝对路径后，在当前 VS Code 窗口用 **Terminal → New Terminal** 新建终端，直接确认远端新进程是 Zsh。排查时可在新开的终端运行 `ps -p $$ -o comm=,args=`，查看实际进程。
