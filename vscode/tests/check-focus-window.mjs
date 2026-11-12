import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const source = await readFile(new URL('../focus-window.js', import.meta.url), 'utf8');
const execute = new (Object.getPrototypeOf(async function () {}).constructor)('vscode', 'args', source);
// Exercise both sidebar positions, all visibility combinations and every start
// group. Empty groups need the same treatment as groups with a file open.
for (const location of ['left', 'right']) {
  for (let sidebars = 0; sidebars < 4; sidebars++) {
    for (const count of [1, 2, 4, 10]) {
      const groups = Array.from({ length: count }, (_, i) => ({ viewColumn: i + 1, tabs: [] }));
      const primary = sidebars & 1 ? ['primary'] : [];
      const secondary = sidebars & 2 ? ['secondary'] : [];
      const targets = location === 'right'
        ? [...secondary, ...groups, ...primary] : [...primary, ...groups, ...secondary];
      for (let index = 1; index <= 10; index++) {
        for (const start of groups) {
          let focused = 'sidebar';
          const calls = [];
          const tabGroups = { all: [...groups].reverse(), activeTabGroup: start };
          const vscode = {
            window: { tabGroups },
            workspace: { getConfiguration: () => ({ get: () => location }) },
            commands: { executeCommand: async command => {
              calls.push(command);
              if (command === 'workbench.action.focusSideBar') focused = 'primary';
              else if (command === 'workbench.action.focusAuxiliaryBar') focused = 'secondary';
              else if (command === 'workbench.action.focusActiveEditorGroup') focused = tabGroups.activeTabGroup;
              else if (command === 'workbench.action.focusNextGroup') {
                const next = (groups.indexOf(tabGroups.activeTabGroup) + 1) % count;
                focused = tabGroups.activeTabGroup = groups[next];
              } else assert.fail(`Unexpected command: ${command}`);
            } },
          };
          await execute(vscode, { index, sidebars });
          assert.equal(focused, targets[index - 1] ?? 'sidebar');
          if (!targets[index - 1]) assert.deepEqual(calls, []);
          assert.ok(calls.length <= count + 1, 'Focus traversal must be bounded');
          assert.equal(tabGroups.all.length, count, 'Never create or close groups');
        }
      }
    }
  }
}

// Resolve the actual native rules against representative keyboard contexts.
const bindings = JSON.parse(await readFile(new URL('../keybindings.json', import.meta.url), 'utf8'));
const numbered = bindings.filter(b => /^space [0-9]$/.test(b.key));
assert.equal(numbered.length, 40);
const matches = (when, context) => {
  const expression = when.replace(/[\w.]+/g, token => {
    if (['normal', 'scminput'].includes(token)) return JSON.stringify(token);
    return JSON.stringify(context[token] ?? false);
  });
  return Function(`return (${expression})`)();
};
const normal = { 'neovim.init': true, editorTextFocus: true, inputFocus: true,
  editorLangId: 'cpp', 'neovim.mode': 'normal' };
for (let sidebars = 0; sidebars < 4; sidebars++) {
  const visibility = { sideBarVisible: !!(sidebars & 1), auxiliaryBarVisible: !!(sidebars & 2) };
  const contexts = [{ 'neovim.init': true, editorAreaFocus: true, activeEditorGroupEmpty: true },
    { 'neovim.init': true, sideBarFocus: true }, { 'neovim.init': true, auxiliaryBarFocus: true }];
  for (const context of contexts) {
    for (const digit of '1234567890') {
      const resolved = numbered.filter(b => b.key === `space ${digit}` && matches(b.when, { ...context, ...visibility }));
      assert.equal(resolved.length, 1);
      assert.equal(resolved[0].command, 'vscode-neovim.lua');
      assert.equal(resolved[0].args, `vim.cmd('DotfilesFocusWindow ${Number(digit) || 10} ${sidebars}')`);
    }
  }
  // Any active native Space chord steals the prefix from *all* Neovim Space
  // mappings, including gs and lr. Only a single-key forwarder may own Space.
  for (const isInDiffEditor of [false, true]) {
    const context = { ...normal, ...visibility, isInDiffEditor };
    assert.deepEqual(bindings.filter(b => b.key.startsWith('space ') && matches(b.when, context)), []);
    const forwards = bindings.filter(b => b.key === 'space' && matches(b.when, context));
    assert.equal(forwards.length, 1);
    assert.equal(forwards[0].command, 'vscode-neovim.send');
    assert.equal(forwards[0].args, `<Cmd>lua vim.g.dotfiles_focus_sidebars = ${sidebars}<CR><Space>`);
  }
  for (const context of [
    { ...normal, 'neovim.mode': 'insert' }, { ...normal, 'neovim.mode': 'visual' },
    { ...normal, editorLangId: 'scminput' }, { ...normal, inQuickOpen: true },
    { 'neovim.init': true, auxiliaryBarFocus: true, inputFocus: true },
    { 'neovim.init': true, sideBarFocus: true, terminalFocus: true },
    { ...normal, 'neovim.init': false },
  ]) assert.equal(numbered.filter(b => matches(b.when, { ...context, ...visibility })).length, 0);
}
console.log('PASS: sidebar visibility/position, existing and empty groups, bounds, digits 1–0, context guards, and no editor Space chord conflicts (including diffs)');
