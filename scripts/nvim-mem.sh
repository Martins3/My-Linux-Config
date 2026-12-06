#!/usr/bin/env bash
set -E -e -u -o pipefail

ps -axo pid=,ppid=,rss=,args= | awk '
{
	pid = $1
	ppid[pid] = $2
	rss[pid] = $3
	sub(/^[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]+[0-9]+[[:space:]]*/, "")
	args[pid] = $0
	children[ppid[pid]] = children[ppid[pid]] " " pid
	all_pids[++n] = pid

	cmd = args[pid]
	sub(/[[:space:]].*$/, "", cmd)
	base = cmd
	sub(/^.*\//, "", base)
	name[pid] = base

	if (base == "awk") {
		next
	}
	if (base == "nvim") {
		group[pid] = "nvim"
		if (args[pid] ~ /--embed/) {
			name[pid] = "nvim --embed"
		}
	} else if (args[pid] ~ /Visual Studio Code\.app/ || args[pid] ~ /\.vscode-server/ || base == "code") {
		group[pid] = "vscode"
		if (args[pid] ~ /Visual Studio Code\.app\/Contents\/MacOS\/Code/) {
			name[pid] = "Code"
		} else if (args[pid] ~ /chrome_crashpad_handler/) {
			name[pid] = "crashpad_handler"
		} else if (args[pid] ~ /\.vscode-server/) {
			name[pid] = "vscode-server"
		}
	} else if (base == "node") {
		# 对 node 子进程，提取脚本名或工具名（如 bash-language-server、markdown-preview）
		split(args[pid], tok, /[[:space:]]+/)
		if (tok[2] != "") {
			script = tok[2]
			sub(/^.*\//, "", script)
			if (script == "index.js" && tok[2] ~ /lazy\/[^\/]+\//) {
				match(tok[2], /lazy\/[^\/]+/)
				script = substr(tok[2], RSTART + 5, RLENGTH - 5)
			}
			name[pid] = script
		}
	}
}

function sum_tree(p,    arr, cnt, i, total) {
	total = rss[p]
	cnt = split(children[p], arr, " ")
	for (i = 1; i <= cnt; i++) {
		if (arr[i] != "") {
			total += sum_tree(arr[i])
		}
	}
	return total
}

function count_desc(p,    arr, cnt, i, total) {
	total = 0
	cnt = split(children[p], arr, " ")
	for (i = 1; i <= cnt; i++) {
		if (arr[i] != "") {
			total += 1 + count_desc(arr[i])
		}
	}
	return total
}

function print_children(p, indent,    arr, cnt, i, c) {
	cnt = split(children[p], arr, " ")
	for (i = 1; i <= cnt; i++) {
		c = arr[i]
		if (c != "") {
			printf "%-7s %-8s %10.1f %10s %10s %6s  %s%s\n", "", c, rss[c] / 1024, "", "", "", indent, name[c]
			print_children(c, indent "  ")
		}
	}
}

function print_group(target, show_children,    i, p, self_kb, total_kb, child_kb, procs, g_self, g_total, g_count) {
	g_self = 0
	g_total = 0
	g_count = 0

	for (i = 1; i <= n; i++) {
		p = all_pids[i]
		# 只从该分组的顶层进程开始统计，避免把子进程重复计算
		if (group[p] == target && group[ppid[p]] != target) {
			self_kb = rss[p]
			total_kb = sum_tree(p)
			child_kb = total_kb - self_kb
			procs = 1 + count_desc(p)

			g_self += self_kb
			g_total += total_kb
			g_count++

			printf "%-7s %-8s %10.1f %10.1f %10.1f %6d  %s\n", target, p, self_kb / 1024, child_kb / 1024, total_kb / 1024, procs, name[p]
			if (show_children) {
				print_children(p, "  ")
			}
		}
	}

	if (g_count == 0) {
		printf "%-7s %-8s %10s %10s %10s %6s  %s\n", target, "-", "0.0", "0.0", "0.0", "0", "-"
	} else {
		printf "%-7s %-8s %10.1f %10.1f %10.1f %6d  %s\n", target, "SUBTOTAL", g_self / 1024, (g_total - g_self) / 1024, g_total / 1024, g_count, "instances"
	}

	grand_self += g_self
	grand_total += g_total
}

END {
	printf "%-7s %-8s %10s %10s %10s %6s  %s\n", "APP", "PID", "SELF(MB)", "CHILD(MB)", "TOTAL(MB)", "PROCS", "NAME"
	grand_self = 0
	grand_total = 0

	print_group("nvim", 1)
	print ""
	print_group("vscode", 0)

	printf "%-7s %-8s %10.1f %10.1f %10.1f %6s  %s\n", "ALL", "TOTAL", grand_self / 1024, (grand_total - grand_self) / 1024, grand_total / 1024, "-", "nvim + vscode"
}
'
