//! 仿照 tmux 的 automatic-rename：用每个 tab 中聚焦 pane 的 cwd 的 basename 作为 tab 名。
//!
//! - 只改默认名（Tab #N）、空名以及本插件自己起的名字；手动改过名的 tab 不再自动改
//! - 处于 RenameTab 模式时不改名，避免打断正在输入的名字
//! - cwd 优先取 shell 进程的工作目录（等同 tmux 的 pane_current_path），取不到再用 OSC 7

use std::collections::{BTreeMap, HashMap, HashSet};
use zellij_tile::prelude::*;

#[derive(Default)]
struct State {
    tabs: Vec<TabInfo>,
    panes: PaneManifest,
    // tab_id -> 本插件最后一次设置的名字
    auto_names: HashMap<usize, String>,
    renaming: bool,
}

register_plugin!(State);

impl ZellijPlugin for State {
    fn load(&mut self, _configuration: BTreeMap<String, String>) {
        request_permission(&[
            PermissionType::ReadApplicationState,
            PermissionType::ChangeApplicationState,
        ]);
        subscribe(&[
            EventType::PermissionRequestResult,
            EventType::TabUpdate,
            EventType::PaneUpdate,
            EventType::ModeUpdate,
            EventType::CwdChanged,
        ]);
    }

    fn update(&mut self, event: Event) -> bool {
        match event {
            Event::PermissionRequestResult(_) => {}
            Event::TabUpdate(tabs) => self.tabs = tabs,
            Event::PaneUpdate(panes) => self.panes = panes,
            Event::ModeUpdate(mode) => self.renaming = mode.mode == InputMode::RenameTab,
            Event::CwdChanged(..) => {}
            _ => return false,
        }
        self.rename_tabs();
        false
    }

    fn render(&mut self, _rows: usize, _cols: usize) {}
}

impl State {
    fn rename_tabs(&mut self) {
        if self.renaming || self.panes.panes.len() != self.tabs.len() {
            return;
        }
        for tab in &self.tabs {
            if !self.is_auto(tab) {
                continue;
            }
            let Some(panes) = self.panes.panes.get(&tab.position) else {
                continue;
            };
            let Some(name) = name_for_panes(panes) else {
                continue;
            };
            if name != tab.name {
                rename_tab_with_id(tab.tab_id as u64, &name);
            }
            self.auto_names.insert(tab.tab_id, name);
        }
        let alive: HashSet<usize> = self.tabs.iter().map(|t| t.tab_id).collect();
        self.auto_names.retain(|id, _| alive.contains(id));
    }

    fn is_auto(&self, tab: &TabInfo) -> bool {
        tab.name.is_empty()
            || is_default_name(&tab.name)
            || self.auto_names.get(&tab.tab_id) == Some(&tab.name)
    }
}

fn is_default_name(name: &str) -> bool {
    name.strip_prefix("Tab #")
        .is_some_and(|n| !n.is_empty() && n.bytes().all(|b| b.is_ascii_digit()))
}

fn name_for_panes(panes: &[PaneInfo]) -> Option<String> {
    let terminals = || panes.iter().filter(|p| !p.is_plugin && !p.exited);
    let pane = terminals()
        .find(|p| p.is_focused && !p.is_floating)
        .or_else(|| terminals().find(|p| p.is_focused))
        .or_else(|| terminals().next())?;
    let cwd = get_pane_cwd(PaneId::Terminal(pane.id))
        .ok()
        .map(|p| p.to_string_lossy().into_owned())
        .or_else(|| pane.command_state.cwd.as_ref().map(|c| c.path.clone()))?;
    Some(short_name(&cwd))
}

fn short_name(path: &str) -> String {
    let path = path.trim_end_matches('/');
    if path.is_empty() {
        return "/".to_string();
    }
    let parts: Vec<&str> = path.split('/').collect();
    let is_home = path == "/root"
        || (parts.len() == 3 && parts[0].is_empty() && matches!(parts[1], "Users" | "home"));
    if is_home {
        return "~".to_string();
    }
    parts.last().unwrap_or(&path).to_string()
}
