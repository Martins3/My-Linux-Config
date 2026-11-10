"""Check that installing Tasks preserves user entries and creates the source link."""

import copy
import json
from pathlib import Path
import sys
import tempfile

root = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(root))
from install import link_config, merge_tasks

managed = json.loads((root / "tasks.json").read_text())
current = {
    "version": "2.0.0",
    "inputs": [{"id": "args", "type": "promptString", "description": "Arguments"}],
    "tasks": [
        {"label": "Personal task", "type": "process", "command": "make"},
        {"label": "Dotfiles: Yazi", "command": "old-yazi"},
    ],
}
original = copy.deepcopy(current)
merged = merge_tasks(current, managed)
assert current == original
assert merged["inputs"] == current["inputs"]
assert merged["tasks"][0] == current["tasks"][0]
assert merged["tasks"][1:] == managed["tasks"]
assert merge_tasks(merged, managed) == merged
try:
    merge_tasks({"version": "0.1.0"}, managed)
except ValueError:
    pass
else:
    raise AssertionError("Legacy tasks must require a manual merge")

with tempfile.TemporaryDirectory() as directory:
    directory = Path(directory)
    source, target = directory / "source.json", directory / "tasks.json"
    source.write_text(json.dumps(managed))
    target.write_text(json.dumps(current))
    link_config(target, source, merged)
    assert target.is_symlink() and target.resolve() == source.resolve()
    assert json.loads(target.read_text()) == merged
    link_config(target, source, merged)
    assert json.loads(source.read_text()) == merged

print("PASS: user Tasks and inputs survive installation; managed labels update; source links are idempotent")
