import Foundation
import WorkspaceCore

func edgeChecks() -> [(String, () throws -> Void)] { [
    ("Plugging the monitors back in brings back what the desk was showing", {
        var (state, _, _, zen2, _) = deskState()
        state.ensureProfile(displays: desk)
        _ = state.enterProfile(displays: desk)
        state.select(workspace: 2, in: "browser", displays: desk)
        state.summon(zen2, into: landscape, replacing: "agents")
        // Unplugged: on the laptop alone, Browser moves on to another workspace.
        state.ensureProfile(displays: [laptop])
        try expect(state.enterProfile(displays: [laptop]))
        state.select(workspace: 1, in: "browser", displays: [laptop])
        state.pruneOverrides(live: Set(state.windows.map(\.id)), displays: [laptop])
        try expect(state.overrides.isEmpty)
        // Plugged back in.
        state.ensureProfile(displays: desk)
        try expect(state.enterProfile(displays: desk))
        try expect(state.workspace(of: "browser") == 2)
        try expect(state.overrides["landscape|agents"] == Slot(category: "browser", workspace: 2))
        // And the laptop remembers its own side.
        _ = state.enterProfile(displays: [laptop])
        try expect(state.workspace(of: "browser") == 1)
        try expect(!state.enterProfile(displays: [laptop]))
    }),
    ("A remembered workspace that has since emptied gives way to one with a window", {
        var (state, _, zen1, zen2, _) = deskState()
        state.select(workspace: 2, in: "browser", displays: desk)
        state.settle(visible: Set(state.windows.map(\.id)).subtracting([zen2]), displays: desk)
        try expect(state.workspace(of: "browser") == 1)
        state.settle(visible: Set(state.windows.map(\.id)).subtracting([zen1, zen2]), displays: desk)
        try expect(state.workspace(of: "browser") == 1)
    }),
    ("Simulators share one workspace, and take only the room they need", {
        var (state, _, _, _, rex) = deskState()
        let live = { (state: DesktopState) in Set(state.windows.map(\.id)) }
        try expect(state.companionSlot(for: "com.apple.iphonesimulator", live: live(state)) == nil)
        var phone = WindowRecord(appID: "com.apple.iphonesimulator", title: "iPhone 16 Pro", category: "agents", workspace: 2)
        state.windows.append(phone)
        let slot = try state.companionSlot(for: "dev.reactnative.devtools", live: live(state)).unwrap()
        try expect(slot == Slot(category: "agents", workspace: 2))
        try expect(state.companionSlot(for: "com.superlogical.rex", live: live(state)) == nil)
        // One that had landed elsewhere is gathered in, and sharing isn't undone.
        let tools = WindowRecord(appID: "dev.reactnative.devtools", title: "DevTools", category: "agents", workspace: 4)
        state.windows.append(tools)
        state.gather(live: live(state))
        state.separate(live: live(state))
        try expect(state.record(tools.id)?.workspace == 2 && state.record(rex)?.workspace == 1)
        phone = try state.record(phone.id).unwrap()
        state.select(workspace: 2, in: "agents", displays: desk)
        let windows = state.windows.map { LiveWindow(id: $0.id, frame: Frame(x: 0, y: 0, width: $0.id == phone.id ? 420 : 900, height: 900), fixed: $0.id == phone.id) }
        let plan = state.plan(displays: desk, live: windows)
        let narrow = try frame(phone.id, plan).unwrap(), wide = try frame(tools.id, plan).unwrap()
        try expect(narrow.width == 420 && wide.width > 1400 && abs(narrow.x + narrow.width + 10 - wide.x) < 1)
    }),
    ("Records of closed windows don't pile up", {
        var (state, _, zen1, _, _) = deskState()
        for index in 0..<30 {
            state.windows.append(WindowRecord(appID: "app.zen-browser.zen", title: "Tab \(index)", category: "browser", workspace: 3))
        }
        let live = Set(state.windows.prefix(4).map(\.id))
        state.trim(live: live)
        try expect(state.windows.count == 12 && state.record(zen1) != nil)
        try expect(state.windows.last?.title == "Tab 29" && !state.windows.contains { $0.title == "Tab 21" })
    }),
] }
