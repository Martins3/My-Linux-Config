"""Check that installing Tasks preserves user entries and creates the source link."""

import copy
import json
from pathlib import Path
import sys
import tempfile

root = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(root))
from install import link_config, merge_tasks, strip_bookmark_inline_actions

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

with tempfile.TemporaryDirectory() as directory:
    directory = Path(directory)
    manifest = directory / "extensions/alefragnani.bookmarks-1.0.0/package.json"
    manifest.parent.mkdir(parents=True)
    menu = [
        {"command": "_bookmarks.deleteBookmark", "group": "bookmark@2"},
        {"command": "_bookmarks.deleteBookmark", "group": "inline@2"},
        {"command": "_bookmarks.clearFromFile"},
        {"command": "_bookmarks.clearFromFile", "group": "inline"},
    ]
    manifest.write_text(json.dumps({"contributes": {"menus": {"view/item/context": menu, "view/title": menu}}}))
    cache = directory / "cache/profile/extensions.user.en.cache"
    builtin = directory / "cache/profile/extensions.builtin.cache"
    cache.parent.mkdir(parents=True)
    cache.write_text("{}")
    builtin.write_text("{}")
    assert strip_bookmark_inline_actions(directory / "extensions", directory / "cache") == [manifest]
    menus = json.loads(manifest.read_text())["contributes"]["menus"]
    assert menus["view/item/context"] == [menu[0], menu[2]]
    assert menus["view/title"] == menu
    assert not cache.exists() and builtin.exists()
    cache.write_text("{}")
    # Already patched: leave the manifest and the scan cache alone.
    assert strip_bookmark_inline_actions(directory / "extensions", directory / "cache") == []
    assert cache.exists()

print("PASS: user Tasks and inputs survive installation; managed labels update; source links are idempotent; Bookmarks inline actions removed once")
