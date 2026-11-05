#!/usr/bin/env bash
set -E -e -u -o pipefail

git_dir=$(git rev-parse --git-dir)
git_common_dir=$(realpath "$(git rev-parse --git-common-dir)")

# ~/data/vn/.git/worktrees/nice
echo "git_dir : $git_dir"

# ~/data/vn/.git
echo "git_common_dir : $git_common_dir"

function is_in_worktree() {
	# 如果 git_dir 包含 worktrees，则说明在 worktree 中
	[[ $git_dir == *worktrees* ]]
}

function log() {
	echo "😻 : $1"
}

function get_repo_name() {
	# 从 git_dir 提取 worktree 名称（如 nice）
	if is_in_worktree; then
		basename "$git_dir"
	else
		basename "$(dirname "$git_common_dir")"
	fi
}

function get_main_repo_name() {
	# 从 git_common_dir 提取主仓库名称（如 vn）
	basename "$(dirname "$git_common_dir")"
}

get_repo_name
get_main_repo_name

if ! git diff --cached --quiet; then
	commit_msg="😋 $(get_repo_name)"
	log "commit"
	git commit -m "$commit_msg"
fi

if is_in_worktree; then
	:
else
	log "push"
	if ! git push; then
		log "pull"
		git pull --rebase --autostash
		git push
	fi
fi
