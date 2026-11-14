"""Install the macOS VS Code bridge and symlink its configuration."""

import datetime
import json
import os
from pathlib import Path
import re
import shutil
import shlex
import subprocess
import textwrap


ROOT = Path(__file__).resolve().parent
HOME = Path.home()
USER = HOME / "Library/Application Support/Code/User"
CODE = shutil.which("code") or "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"


def convert_snippets(source_dir):
    """Convert the simple SnipMate forms used by C/C++/Markdown, without eval."""
    result = {}
    for scope in ("c", "cpp", "markdown"):
        current, body = None, []

        def finish():
            if current is None:
                return
            while body and not body[-1].strip():
                body.pop()
            content = textwrap.dedent("\n".join(body))
            if re.search(r"(?<!\\)`", content):
                raise ValueError(f"Dynamic SnipMate expressions need manual conversion: {scope}/{current[0]}")
            name = f"dotfiles.{scope}.{current[0]}"
            if name in result:
                raise ValueError(f"Duplicate snippet prefix needs manual conversion: {name}")
            result[name] = {
                "scope": "cpp,cuda-cpp" if scope == "cpp" else scope, "prefix": current[0],
                "body": content.replace(r"\`", "`").split("\n"),
                "description": current[1] if len(current) > 1 else current[0],
            }

        for line in (source_dir / (scope + ".snippets")).read_text().splitlines():
            if line.startswith("snippet "):
                finish()
                current, body = shlex.split(line[len("snippet "):]), []
                if not 1 <= len(current) <= 2:
                    raise ValueError(f"Unsupported SnipMate header: {line}")
            elif line.startswith("priority "):
                continue  # VS Code controls candidate ordering.
            elif not line or line[0].isspace():
                if current is not None:
                    body.append(line)
            elif not line.startswith("#"):
                raise ValueError(f"Unsupported SnipMate directive: {line}")
        finish()
    return result


def load_friendly_snippets(source_dir):
    """Reuse the same TextMate corpus as terminal Neovim in native VS Code."""
    manifest = json.loads((source_dir / "package.json").read_text())
    result = {}
    for entry in manifest["contributes"]["snippets"]:
        languages = entry["language"]
        if isinstance(languages, str):
            languages = [languages]
        if "cpp" in languages:
            languages = [*languages, "cuda-cpp"]
        for name, snippet in json.loads((source_dir / entry["path"]).read_text()).items():
            result[f"friendly.{entry['path']}.{name}"] = {
                **snippet, "scope": ",".join(languages),
            }
    return result


def run(*args):
    return subprocess.run(args, check=True, text=True, capture_output=True).stdout


def link_config(path, source, value):
    # Preserve existing user-only entries in the repository before linking.
    if json.loads(source.read_text()) != value:
        source.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n")
    if path.is_symlink() and path.resolve() == source:
        return
    if path.exists() or path.is_symlink():
        path.unlink()  # main() has already backed up the previous contents.
    path.symlink_to(source)


def merge_tasks(current, managed):
    """Keep user tasks and inputs; repository task labels are managed."""
    if current.get("version", "2.0.0") != "2.0.0":
        raise ValueError("Existing tasks.json must use version 2.0.0; merge manually")
    labels = {task["label"] for task in managed["tasks"]}
    return {**current, **managed, "tasks": [
        task for task in current.get("tasks", []) if task.get("label") not in labels
    ] + managed["tasks"]}


def strip_bookmark_inline_actions(extensions_dir, cache_dir):
    """Drop Bookmarks row buttons, which the native list focuses on Tab before keybindings.

    The same commands stay in the item context menu. Returns the patched manifests.
    """
    patched = []
    for manifest in sorted(extensions_dir.glob("alefragnani.bookmarks-*/package.json")):
        data = json.loads(manifest.read_text())
        menus = data["contributes"]["menus"]
        items = menus.get("view/item/context", [])
        kept = [item for item in items if not item.get("group", "").startswith("inline")]
        if kept != items:
            menus["view/item/context"] = kept
            manifest.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n")
            patched.append(manifest)
    if patched:
        # VS Code otherwise keeps serving the old manifest from its scan cache.
        for cache in cache_dir.glob("*/extensions.user*.cache"):
            cache.unlink()
    return patched


def main():
    nvim = shutil.which("nvim")
    if not nvim or not Path(CODE).is_file():
        raise SystemExit("Requires macOS VS Code and nvim on PATH")
    USER.mkdir(parents=True, exist_ok=True)
    # Refuse to discard comments or unrelated settings in JSONC files.
    settings_path = USER / "settings.json"
    keys_path = USER / "keybindings.json"
    tasks_path = USER / "tasks.json"
    snippets_path = USER / "snippets/dotfiles.code-snippets"
    snippets = convert_snippets(ROOT.parent / "nvim/snippets")
    try:
        settings = json.loads(settings_path.read_text()) if settings_path.exists() else {}
        keys = json.loads(keys_path.read_text()) if keys_path.exists() else []
        tasks = json.loads(tasks_path.read_text()) if tasks_path.exists() else {}
    except json.JSONDecodeError as exc:
        raise SystemExit("Existing VS Code configuration contains JSONC; merge manually using README.md") from exc
    managed_keys = json.loads((ROOT / "keybindings.json").read_text())
    keys = [k for k in keys if not any(
        k.get("key") == m["key"] and k.get("when") == m.get("when") for m in managed_keys
    )] + managed_keys
    settings.update(json.loads((ROOT / "settings.json").read_text()))
    try:
        tasks = merge_tasks(tasks, json.loads((ROOT / "tasks.json").read_text()))
    except ValueError as exc:
        raise SystemExit(str(exc)) from exc
    settings.update({
        "vscode-neovim.neovimExecutablePaths.darwin": nvim,
        "vscode-neovim.neovimInitVimPaths.darwin": str(ROOT / "init.lua"),
    })
    data = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share")) / "nvim"
    friendly = data / "vscode-plugins/friendly-snippets"
    if not friendly.exists():
        friendly.parent.mkdir(parents=True, exist_ok=True)
        run("git", "clone", "https://github.com/rafamadriz/friendly-snippets.git", str(friendly))
    snippets = {**load_friendly_snippets(friendly), **snippets}
    for name, url in json.loads((ROOT / "plugins.json").read_text()).items():
        target = data / "vscode-plugins" / name
        if not target.exists():
            target.parent.mkdir(parents=True, exist_ok=True)
            run("git", "clone", url, str(target))
    backup = USER / ("dotfiles-backup-" + datetime.datetime.now().strftime("%Y%m%d-%H%M%S-%f"))
    backup.mkdir()
    for path in (settings_path, keys_path, tasks_path, snippets_path):
        if path.exists():
            shutil.copy2(path, backup / path.name)
    for name in ("settings.json", "keybindings.json", "tasks.json"):
        shutil.copy2(ROOT / name, backup / ("repository-" + name))
    extensions = run(CODE, "--list-extensions", "--show-versions")
    (backup / "extensions.txt").write_text(extensions)
    # Install first, so a failed download leaves the current Vim extension intact.
    for extension in (
        "asvetliakov.vscode-neovim",
        "Catppuccin.catppuccin-vsc",
        "ms-vscode-remote.remote-ssh",
        "ms-vscode.cmake-tools",
        "openai.chatgpt",
        "alefragnani.Bookmarks",
        "eamodio.gitlens",
        "ms-python.python",
        "ms-python.vscode-pylance",
        "charliermarsh.ruff",
        "myriad-dreamin.tinymist",
        "esbenp.prettier-vscode",
    ):
        print(run(CODE, "--install-extension", extension))
    for manifest in strip_bookmark_inline_actions(HOME / ".vscode/extensions", USER.parent / "CachedProfilesData"):
        print(f"Removed Bookmarks inline actions: {manifest}")
    generated = ROOT / "generated/snippets.code-snippets"
    generated.parent.mkdir(parents=True, exist_ok=True)
    if not generated.exists():
        generated.write_text("{}\n")
    snippets_path.parent.mkdir(parents=True, exist_ok=True)
    link_config(snippets_path, generated, snippets)
    link_config(settings_path, ROOT / "settings.json", settings)
    link_config(keys_path, ROOT / "keybindings.json", keys)
    link_config(tasks_path, ROOT / "tasks.json", tasks)
    # macOS otherwise treats held movement keys as accent-menu input.
    run("defaults", "write", "com.microsoft.VSCode", "ApplePressAndHoldEnabled", "-bool", "false")
    if any(line.lower().startswith("vscodevim.vim@") for line in extensions.splitlines()):
        # CLI has no persistent disable option. Save the version for rollback.
        print(run(CODE, "--uninstall-extension", "vscodevim.vim"))
    if any(line.lower().startswith("davidanson.vscode-markdownlint@") for line in extensions.splitlines()):
        print(run(CODE, "--uninstall-extension", "DavidAnson.vscode-markdownlint"))
    print(f"Installed. Backup: {backup}\nFully quit and reopen VS Code to apply macOS key repeat.")


if __name__ == "__main__":
    main()
