#!/usr/bin/env python3
import re
import subprocess
from collections import defaultdict
from dataclasses import dataclass

# (分组, 是否展开子进程, 未运行时是否显示)
GROUPS = [
    ("nvim", True, True),
    ("vscode", False, True),
    ("chrome", False, False),
    ("edge", False, False),
    ("firefox", False, False),
    ("safari", False, False),
    # WebKit XPC 及 Safari 系统服务由 Safari、Mail 等所有 WebKit 应用共享，单独统计
    ("webkit", False, False),
]

# 其他程序按内存列出前几名
TOP_OTHERS = 3

ROW = "{:<7} {:<8} {:>10} {:>10} {:>10} {:>6}  {}"


@dataclass
class Proc:
    ppid: str
    rss: int
    group: str | None
    name: str
    program: str


def node_name(args: str) -> str:
    # 对 node 子进程，提取脚本名或工具名（如 bash-language-server、markdown-preview）
    tok = args.split()
    if len(tok) < 2:
        return "node"
    script = tok[1].rsplit("/", 1)[-1]
    m = re.search(r"lazy/([^/]+)/", tok[1])
    if script == "index.js" and m:
        script = m.group(1)
    return script


def classify(args: str) -> tuple[str | None, str]:
    base = args.split(maxsplit=1)[0].rsplit("/", 1)[-1]
    # 浏览器路径含空格，去掉 " --" 之后的参数再取可执行文件名
    app = re.sub(r" --.*$", "", args).rsplit("/", 1)[-1]

    if base == "nvim":
        return "nvim", "nvim --embed" if "--embed" in args else "nvim"
    if "Visual Studio Code.app" in args or ".vscode-server" in args or base == "code":
        if "Visual Studio Code.app/Contents/MacOS/Code" in args:
            return "vscode", "Code"
        if "chrome_crashpad_handler" in args:
            return "vscode", "crashpad_handler"
        if ".vscode-server" in args:
            return "vscode", "vscode-server"
        return "vscode", base
    # 只匹配可执行文件路径，避免命令参数里出现 .app 路径时误判
    if re.match(r"[^ ]*/Google Chrome\.app/", args):
        return "chrome", app
    # Teams 内嵌的 Edge WebView 位于 Microsoft Teams.app 中，不会匹配
    if re.match(r"[^ ]*/Microsoft Edge\.app/", args):
        return "edge", app
    if re.match(r"[^ ]*/Firefox[^/]*\.app/", args):
        return "firefox", app
    if re.match(r"[^ ]*/Safari\.app/", args):
        return "safari", app
    if app.startswith(("com.apple.WebKit.", "com.apple.Safari")):
        return "webkit", app
    if base == "node":
        return None, node_name(args)
    return None, base


def program(args: str) -> str:
    # 同一 .app 包内的进程（主进程、Helper、crashpad 等）合并为一个程序
    m = re.match(r"/.*?/([^/]+)\.app/", args)
    return m.group(1) if m else args.split(maxsplit=1)[0].rsplit("/", 1)[-1]


def main() -> None:
    out = subprocess.run(
        ["ps", "-axo", "pid=,ppid=,rss=,args="],
        capture_output=True,
        text=True,
        check=True,
    ).stdout

    procs: dict[str, Proc] = {}
    children: dict[str, list[str]] = defaultdict(list)
    for line in out.splitlines():
        pid, ppid, rss, args = line.split(maxsplit=3)
        group, name = classify(args)
        procs[pid] = Proc(ppid, int(rss), group, name, program(args))
        children[ppid].append(pid)

    def tree(pid: str) -> list[str]:
        pids = [pid]
        for c in children[pid]:
            pids += tree(c)
        return pids

    def print_children(pid: str, indent: str) -> None:
        for c in children[pid]:
            print(
                ROW.format(
                    "",
                    c,
                    f"{procs[c].rss / 1024:.1f}",
                    "",
                    "",
                    "",
                    indent + procs[c].name,
                )
            )
            print_children(c, indent + "  ")

    def is_top(p: Proc, target: str) -> bool:
        parent = procs.get(p.ppid)
        # 只从该分组的顶层进程开始统计，避免把子进程重复计算
        return p.group == target and not (parent and parent.group == target)

    def print_group(
        target: str, show_children: bool, show_empty: bool, first: bool
    ) -> tuple[int, int] | None:
        tops = [pid for pid, p in procs.items() if is_top(p, target)]
        if not tops and not show_empty:
            return None
        if not first:
            print()

        g_self = g_total = g_count = 0
        for pid in tops:
            p = procs[pid]
            pids = tree(pid)
            total = sum(procs[x].rss for x in pids)
            g_self += p.rss
            g_total += total
            g_count += 1
            print(
                ROW.format(
                    target,
                    pid,
                    f"{p.rss / 1024:.1f}",
                    f"{(total - p.rss) / 1024:.1f}",
                    f"{total / 1024:.1f}",
                    len(pids),
                    p.name,
                )
            )
            if show_children:
                print_children(pid, "  ")

        if g_count == 0:
            print(ROW.format(target, "-", "0.0", "0.0", "0.0", "0", "-"))
        else:
            print(
                ROW.format(
                    target,
                    "SUBTOTAL",
                    f"{g_self / 1024:.1f}",
                    f"{(g_total - g_self) / 1024:.1f}",
                    f"{g_total / 1024:.1f}",
                    g_count,
                    "instances",
                )
            )
        return g_self, g_total

    print(
        ROW.format("APP", "PID", "SELF(MB)", "CHILD(MB)", "TOTAL(MB)", "PROCS", "NAME")
    )
    grand_self = grand_total = 0
    shown = []
    for i, (target, show_children, show_empty) in enumerate(GROUPS):
        res = print_group(target, show_children, show_empty, i == 0)
        if res is None:
            continue
        shown.append(target)
        grand_self += res[0]
        grand_total += res[1]

    print(
        ROW.format(
            "ALL",
            "TOTAL",
            f"{grand_self / 1024:.1f}",
            f"{(grand_total - grand_self) / 1024:.1f}",
            f"{grand_total / 1024:.1f}",
            "-",
            " + ".join(shown),
        )
    )

    # 已归入分组进程树的进程不再计入其他程序
    covered = {x for pid, p in procs.items() if p.group for x in tree(pid)}
    others: dict[str, list[int]] = defaultdict(lambda: [0, 0])
    for pid, p in procs.items():
        if pid not in covered:
            others[p.program][0] += p.rss
            others[p.program][1] += 1

    print()
    top = sorted(others.items(), key=lambda kv: kv[1][0], reverse=True)
    for prog, (rss, count) in top[:TOP_OTHERS]:
        print(ROW.format("other", "-", "", "", f"{rss / 1024:.1f}", count, prog))


if __name__ == "__main__":
    main()
