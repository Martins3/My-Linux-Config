"""Check source corpus conversion, including literal code and tab stops."""

from pathlib import Path
import sys

root = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(root))
from install import convert_snippets
snippets = convert_snippets(root.parent / "nvim/snippets")
source_count = sum(
    sum(line.startswith("snippet ") for line in (root.parent / "nvim/snippets" / (scope + ".snippets")).read_text().splitlines())
    for scope in ("c", "cpp", "markdown")
)
assert len(snippets) == source_count
assert set(snippet["scope"] for snippet in snippets.values()) == {"c", "cpp", "markdown"}
assert snippets["dotfiles.cpp.qpr"]["body"] == ["std::cout << ${0} << std::endl;"]
assert "${0}" in "\n".join(snippets["dotfiles.cpp.import"]["body"])
assert snippets["dotfiles.markdown.code"]["body"] == ["```c", "${0}", "```"]
assert r"${0}\n" in snippets["dotfiles.c.qpr"]["body"][0]
assert "TRACE_EVENT($1," in snippets["dotfiles.c.ktrace"]["body"][0]
assert "$1 : %llx " in "\n".join(snippets["dotfiles.c.ktrace"]["body"])
print(f"PASS: {len(snippets)} snippets; language scope, tab stops, literal backticks, C escapes and mirrors")
