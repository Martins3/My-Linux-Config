# VS Code 调试 Python 项目（launch.json）

`launch.json` 是 VS Code 的启动/调试配置：在 Run and Debug 面板（Cmd-Shift-D）选择一项，按 F5 用 debugpy 启动程序并挂上调试器，
可以打断点、单步、看变量。不打断点时用 Ctrl-F5（Run Without Debugging）也行，它主要省掉手敲长命令和环境变量。

- 调试器是 debugpy，由 VS Code 的 Python Debugger 扩展自带，项目的 `.venv` 不需要安装。
- 它单步的是 Python 代码；CUDA kernel 内部要用 cuda-gdb，C++ 扩展要用 gdb，不归它管。
- 文件放在项目的 `.vscode/launch.json`。很多上游仓库（例如 SGLang）在 `.gitignore` 里忽略 `.vscode/`，
  配置只存在本地 / 远端工作区，需要长期保留时另存一份到自己的仓库。
- Remote SSH 窗口里，配置和程序都在远端运行。

## 模板

```jsonc
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "server (debug)",
      "type": "debugpy",
      "request": "launch",
      "module": "sglang.launch_server",         // 等价于 python -m；跑脚本用 "program": "${file}"
      "python": "${workspaceFolder}/.venv/bin/python",
      "envFile": "${workspaceFolder}/.vscode/dev.env",
      "cwd": "/tmp",
      "justMyCode": false,                      // 允许单步进入 torch 等第三方库
      "subProcess": true,                       // 跟进 multiprocessing 子进程
      "console": "integratedTerminal",
      "args": ["--model-path", "...", "--tp-size", "${input:tp}", "--port", "30001"]
    }
  ],
  "inputs": [
    { "id": "tp", "type": "pickString", "description": "TP size", "options": ["8", "4"], "default": "8" }
  ]
}
```

- `inputs` 在启动时弹出选择框，适合 TP 大小这类常改的参数。
- `envFile` 是 `KEY=VALUE` 文本，可以用 `${PATH}` 引用已有变量：

  ```sh
  CUDA_HOME=/home/xueshih/data/cuda-13.0
  PATH=/path/to/.venv/bin:/home/xueshih/data/cuda-13.0/bin:${PATH}
  CC=/usr/bin/gcc
  TRITON_CACHE_DIR=/home/xueshih/data/tmp/<实验>/cache/triton
  ```

  同一个文件在终端里也能用：`set -a; source .vscode/dev.env; set +a`。环境变量与平时的启动脚本保持一致，
  尤其是编译器和 JIT 缓存目录，否则调试启动会重新编译。

## 调推理框架（SGLang 等）的注意事项

- **关掉 CUDA graph**（SGLang：`--disable-cuda-graph`）。graph replay 时不执行 Python，forward 里的断点永远不会停。
- **多卡 TP 要 `subProcess: true`**。模型代码跑在 TP0..TPn 子进程里，不跟进子进程只能停在主进程。
- 关掉投机解码等与问题无关的路径，缩小上下文和并发，启动更快。
- 调试服务换一个端口；GPU 显存只能给一个服务，先停掉占卡的常驻服务。
- 再加一个配置向调试服务发请求（`"program": ".../probe.py"`, `"args": ["http://127.0.0.1:30001"]`），
  先起服务，就绪后起请求，断点在请求到达时命中。

实例：`~/data/nv` 的 Qwen4 mock 权重实验（2026-11-13，ComputeLab B300），配置位于远端 `~/data/sglang-latest/.vscode/`。

参见 [Python debugging in VS Code](https://code.visualstudio.com/docs/python/debugging)、
[launch.json 变量](https://code.visualstudio.com/docs/editor/variables-reference)。
