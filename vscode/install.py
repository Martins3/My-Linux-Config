"""Install the VS Code Neovim bridge and symlink its configuration (macOS, Linux, Windows)."""

import datetime
import json
import os
from pathlib import Path
import re
import shutil
import shlex
import subprocess
import sys
import textwrap


ROOT = Path(__file__).resolve().parent
HOME = Path.home()
if sys.platform == "darwin":
    USER = HOME / "Library/Application Support/Code/User"
elif sys.platform == "win32":
    USER = Path(os.environ["APPDATA"]) / "Code/User"
else:
    USER = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config")) / "Code/User"
CODE = shutil.which("code") or (
    "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code" if sys.platform == "darwin" else None
)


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

        for line in (source_dir / (scope + ".snippets")).read_text(encoding="utf-8").splitlines():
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
    manifest = json.loads((source_dir / "package.json").read_text(encoding="utf-8"))
    result = {}
    for entry in manifest["contributes"]["snippets"]:
        languages = entry["language"]
        if isinstance(languages, str):
            languages = [languages]
        if "cpp" in languages:
            languages = [*languages, "cuda-cpp"]
        for name, snippet in json.loads((source_dir / entry["path"]).read_text(encoding="utf-8")).items():
            result[f"friendly.{entry['path']}.{name}"] = {
                **snippet, "scope": ",".join(languages),
            }
    return result


def run(*args):
    return subprocess.run(
        args, check=True, text=True, encoding="utf-8", errors="replace", capture_output=True
    ).stdout


_TRAILING_BRACKET = re.compile(r"\s*[}\]]")


def strip_jsonc(text):
    """Remove VS Code JSONC comments and trailing commas, leaving strings untouched."""

    def scan(source, handle):
        out, i = [], 0
        while i < len(source):
            if source[i] == '"':
                j = i + 1
                while source[j] != '"':
                    j += 2 if source[j] == "\\" else 1
                out.append(source[i:j + 1])
                i = j + 1
            else:
                i = handle(source, i, out)
        return "".join(out)

    def comments(source, i, out):
        if source.startswith("//", i):
            end = source.find("\n", i)
            return len(source) if end < 0 else end
        if source.startswith("/*", i):
            return source.index("*/", i) + 2
        out.append(source[i])
        return i + 1

    def commas(source, i, out):
        if source[i] != "," or not _TRAILING_BRACKET.match(source, i + 1):
            out.append(source[i])
        return i + 1

    return scan(scan(text, comments), commas)


def load_jsonc(path):
    return json.loads(strip_jsonc(path.read_text(encoding="utf-8")))


def link_config(path, source, value):
    text = source.read_text(encoding="utf-8")
    if json.loads(strip_jsonc(text)) != value:
        if strip_jsonc(text) == text:
            # Preserve existing user-only entries in the repository before linking.
            source.write_text(json.dumps(value, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        else:
            # Rewriting would drop the repository comments; the old user file stays in the backup.
            print(f"Kept commented {source.name}; entries only in the previous user file are in the backup")
    if path.is_symlink() and path.resolve() == source:
        return
    if path.exists() or path.is_symlink():
        path.unlink()  # main() has already backed up the previous contents.
    try:
        path.symlink_to(source)
    except OSError:
        # Windows needs Developer Mode or admin rights for symlinks; rerun the installer after edits.
        shutil.copy2(source, path)
        print(f"Copied {source.name}: symlinks are unavailable here")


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
        data = json.loads(manifest.read_text(encoding="utf-8"))
        menus = data["contributes"]["menus"]
        items = menus.get("view/item/context", [])
        kept = [item for item in items if not item.get("group", "").startswith("inline")]
        if kept != items:
            menus["view/item/context"] = kept
            manifest.write_text(json.dumps(data, indent="\t", ensure_ascii=False) + "\n", encoding="utf-8")
            patched.append(manifest)
    if patched:
        # VS Code otherwise keeps serving the old manifest from its scan cache.
        for cache in cache_dir.glob("*/extensions.user*.cache"):
            cache.unlink()
    return patched


def main():
    nvim = shutil.which("nvim")
    if not nvim or not CODE or not Path(CODE).is_file():
        raise SystemExit("Requires the VS Code CLI (code) and nvim on PATH")
    USER.mkdir(parents=True, exist_ok=True)
    settings_path = USER / "settings.json"
    keys_path = USER / "keybindings.json"
    tasks_path = USER / "tasks.json"
    snippets_path = USER / "snippets/dotfiles.code-snippets"
    snippets = convert_snippets(ROOT.parent / "nvim/snippets")
    settings = load_jsonc(settings_path) if settings_path.exists() else {}
    keys = load_jsonc(keys_path) if keys_path.exists() else []
    tasks = load_jsonc(tasks_path) if tasks_path.exists() else {}
    managed_keys = load_jsonc(ROOT / "keybindings.json")
    keys = [k for k in keys if not any(
        k.get("key") == m["key"] and k.get("when") == m.get("when") for m in managed_keys
    )] + managed_keys
    settings.update(load_jsonc(ROOT / "settings.json"))
    try:
        tasks = merge_tasks(tasks, load_jsonc(ROOT / "tasks.json"))
    except ValueError as exc:
        raise SystemExit(str(exc)) from exc
    # Ask nvim: Windows uses %LOCALAPPDATA%/nvim-data, others XDG data.
    data = Path(run(nvim, "--clean", "--headless", "--cmd", "lua io.stdout:write(vim.fn.stdpath('data'))", "--cmd", "qa"))
    friendly = data / "vscode-plugins/friendly-snippets"
    if not friendly.exists():
        friendly.parent.mkdir(parents=True, exist_ok=True)
        run("git", "clone", "https://github.com/rafamadriz/friendly-snippets.git", str(friendly))
    snippets = {**load_friendly_snippets(friendly), **snippets}
    for name, url in json.loads((ROOT / "plugins.json").read_text(encoding="utf-8")).items():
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
    (backup / "extensions.txt").write_text(extensions, encoding="utf-8")
    # Install first, so a failed download leaves the current Vim extension intact.
    for extension in (
        "asvetliakov.vscode-neovim",
        "Catppuccin.catppuccin-vsc",
        "ms-vscode-remote.remote-ssh",
        "ms-vscode.cmake-tools",
        "clice-io.clice",
        "openai.chatgpt",
        "alefragnani.Bookmarks",
        "eamodio.gitlens",
        "ms-python.python",
        "astral-sh.ty",
        "charliermarsh.ruff",
        "myriad-dreamin.tinymist",
        "esbenp.prettier-vscode",
        "mads-hartmann.bash-ide-vscode",
    ):
        print(run(CODE, "--install-extension", extension))
    for manifest in strip_bookmark_inline_actions(HOME / ".vscode/extensions", USER.parent / "CachedProfilesData"):
        print(f"Removed Bookmarks inline actions: {manifest}")
    generated = ROOT / "generated/snippets.code-snippets"
    generated.parent.mkdir(parents=True, exist_ok=True)
    if not generated.exists():
        generated.write_text("{}\n", encoding="utf-8")
    snippets_path.parent.mkdir(parents=True, exist_ok=True)
    link_config(snippets_path, generated, snippets)
    link_config(settings_path, ROOT / "settings.json", settings)
    link_config(keys_path, ROOT / "keybindings.json", keys)
    link_config(tasks_path, ROOT / "tasks.json", tasks)
    if sys.platform == "darwin":
        # macOS otherwise treats held movement keys as accent-menu input.
        run("defaults", "write", "com.microsoft.VSCode", "ApplePressAndHoldEnabled", "-bool", "false")
    if any(line.lower().startswith("vscodevim.vim@") for line in extensions.splitlines()):
        # CLI has no persistent disable option. Save the version for rollback.
        print(run(CODE, "--uninstall-extension", "vscodevim.vim"))
    if any(line.lower().startswith("davidanson.vscode-markdownlint@") for line in extensions.splitlines()):
        print(run(CODE, "--uninstall-extension", "DavidAnson.vscode-markdownlint"))
    if any(line.lower().startswith("llvm-vs-code-extensions.vscode-clangd@") for line in extensions.splitlines()):
        # clice replaces clangd; both would serve the same C/C++ files.
        print(run(CODE, "--uninstall-extension", "llvm-vs-code-extensions.vscode-clangd"))
    if any(line.lower().startswith("ms-python.vscode-pylance@") for line in extensions.splitlines()):
        # ty replaces Pylance; the Python extension pack would otherwise keep it around.
        print(run(CODE, "--uninstall-extension", "ms-python.vscode-pylance"))
    print(f"Installed. Backup: {backup}")
    if sys.platform == "darwin":
        print("Fully quit and reopen VS Code to apply macOS key repeat.")


if __name__ == "__main__":
    main()
