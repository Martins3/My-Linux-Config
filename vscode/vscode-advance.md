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
