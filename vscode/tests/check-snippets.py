"""Check source corpus conversion, including literal code and tab stops."""

from pathlib import Path
import sys

root = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(root))
from install import convert_snippets, load_friendly_snippets
snippets = convert_snippets(root.parent / "nvim/snippets")
source_count = sum(
    sum(line.startswith("snippet ") for line in (root.parent / "nvim/snippets" / (scope + ".snippets")).read_text().splitlines())
    for scope in ("c", "cpp", "markdown")
)
assert len(snippets) == source_count
assert set(snippet["scope"] for snippet in snippets.values()) == {"c", "cpp,cuda-cpp", "markdown"}
assert snippets["dotfiles.cpp.qpr"]["body"] == ["std::cout << ${0} << std::endl;"]
assert "${0}" in "\n".join(snippets["dotfiles.cpp.import"]["body"])
assert snippets["dotfiles.markdown.code"]["body"] == ["```c", "${0}", "```"]
assert r"${0}\n" in snippets["dotfiles.c.qpr"]["body"][0]
assert "TRACE_EVENT($1," in snippets["dotfiles.c.ktrace"]["body"][0]
assert "$1 : %llx " in "\n".join(snippets["dotfiles.c.ktrace"]["body"])
print(f"PASS: {len(snippets)} snippets; language scope, tab stops, literal backticks, C escapes and mirrors")

# Check real upstream snippets when an installed corpus is available.
corpora = [
    Path.home() / ".local/share/nvim/vscode-plugins/friendly-snippets",
    Path.home() / ".local/share/nvim/lazy/friendly-snippets",
]
friendly_dir = next((p for p in corpora if (p / "package.json").exists()), None)
if friendly_dir is not None:
    friendly = load_friendly_snippets(friendly_dir)
    dates = [s for s in friendly.values() if s.get("prefix") == "date"
             and "markdown" in s["scope"].split(",")]
    assert any(s["body"] == ["${CURRENT_YEAR}-${CURRENT_MONTH}-${CURRENT_DATE}"] for s in dates)
    for language, prefix in [("cuda-cpp", "for"), ("cpp", "for"), ("python", "def"), ("shellscript", "if")]:
        assert any(
            language in s["scope"].split(",")
            and prefix in (s["prefix"] if isinstance(s["prefix"], list) else [s["prefix"]])
            for s in friendly.values()
        ), (language, prefix)
    print(f"PASS: {len(friendly)} upstream snippets; dynamic Markdown date, CUDA/C++ loops, Python functions, shell conditionals")
