<p align="center"><img src="packaging/logo/logo-256.png" width="128" alt="Spacey"></p>

# Spacey

A keyboard-first window manager for macOS 26: categories of work, each with
nine workspaces, laid out per monitor and remembered per desk. Built for
multiple monitors and for [Rex](https://www.superlogical.com/rex).

Spacey is early but in daily use. Its core logic is covered by a regression
suite.

## Categories, workspaces and profiles

Open **Set up Spacey** (Option-Comma, or the grid button in the bar) to map
everything by dragging. The Screens tab is a board: every window on the left,
grouped by category, and your monitors on the right with the categories on
each. Drop a window on a category area to put it there in a workspace of its
own, or on one of the area's workspace numbers to put it in that workspace. If
that workspace already has a window, the two swap; hold Option to share it
instead.
Drag a category onto a monitor to move it, hold Option to show it there as
well, or drop it on another category to put it first. In the Categories tab,
drag a window onto any workspace of any category. The window also shows
everything in one place: your monitors drawn to scale with the categories on
each, every category's nine workspaces and the windows in them, and every
shortcut. From there you can add a category to a monitor or move it to another
one, switch a monitor between side by side and one at a time, move any window
to any category and workspace (a workspace can hold several), and rename, add
or delete categories.

Windows are sorted into **categories**, such as Agents, Browser, Comms, Notes
and Media. Every window gets one: by the app (Spacey knows the common ones), then
by the kind of app it says it is (developer tools go to Agents, utilities float
in Others, and so on), then by Apple Intelligence. A window that landed somewhere
only for lack of a better place is re-sorted when Spacey starts. Moving a window
by hand always wins. Each category has **workspaces 1–9**, and each workspace holds one
window. A new window takes its category's next empty workspace.

Each **monitor** holds the categories you put on it. A vertical monitor can show
Comms on top and Browser below, each on its own current workspace. A screen
shows its categories either side by side or one at a time; Option-Control-S
switches between the two. A category with nothing in its current workspace
gives its space to the others.

Every **area** (one category on one monitor) has its own Option-letter. A
category's first monitor, counting left to right, uses the category's letter;
another monitor showing the same category gets the next free letter of its
name. Browser on two monitors is Option-B on one and Option-R on the other. The
bar and the setup board show each area's letter.

A category can also live on **several monitors**, with Browser on two screens
for example. Each monitor then shows its own workspace of that category, and
Option-letter followed by a number changes the copy on the monitor you're on. Picking
a workspace that's already showing on another monitor swaps the two. In setup,
**+ Add** puts a category on a monitor without taking it off the others, and ×
takes it off one monitor. Taking a category off its last monitor parks its
windows and lists it under "Not on a monitor". Spacey leaves it there until you
add it back, or press its Option-letter to bring it to the monitor you're on.

A **profile** is one monitor arrangement: Work desk, Home desk, Laptop. Spacey
keeps one for each set of monitors, recognised by the monitors themselves, and
switches as they come and go, with a short notice naming the profile. Unplug
and the laptop profile takes over; plug back in and every category returns to
its screen. A new set of monitors gets a new profile. If its monitors match a
saved profile's (the same models in the same shapes, like a hot desk), it starts
as a copy of that one; otherwise categories are spread across the screens.

Each profile remembers what it was showing: every category's workspace and any
area a window had taken over. Plug the monitors back in and the desk is as you
left it, except that the window you're using right now stays in front. Spacey
waits until the monitors have held still for about a second before moving
anything, because a dock or hub brings its displays up one at a time.

The top of the Screens tab lists every profile with a small drawing of its
monitors. Click a name to rename it. From a profile's ⋯ menu you can copy its
layout onto the monitors connected now, or delete one you no longer use.

### Apple Intelligence

**Regroup with Apple Intelligence** (in the menu) asks Apple's on-device model
to propose categories from the windows you have open. A new window from an app
that no category claims is sorted by the model. Moving a window by hand
overrides both and teaches Spacey where that app belongs. Without Apple
Intelligence, built-in knowledge of common apps does the sorting. The model
sees only app names, bundle IDs and window titles, and nothing leaves the Mac.

**Others** is the one category that doesn't tile. Finder, System Settings,
Tailscale, Activity Monitor, password managers and similar small tools go
there, along with any app's Settings window, a browser's small sign-in or share
popups, and windows from unsorted apps that can't be zoomed or are dialogs. Apple Intelligence sorts the rest. A window in
Others opens in the middle of the screen you're working on, floating over your
tiles without replacing anything. Minimize or close it and what was underneath is
exactly as it was. Option-O hides every open Others window, or brings the last
one back (with none open, it opens Finder). Drag a window onto Others in setup to
float it, or press Option-Shift-letter to tile it into an area.

When a window that isn't on screen comes forward (a link opened from Slack, Cmd-Tab,
a new window), it **takes over the area you were working in** rather than
appearing somewhere else. That monitor's bar then shows a **↩** button with
what the area showed before, such as ↩ Comms 1, and clicking it puts that back.
Picking a workspace for that area also ends the takeover.

The iOS Simulator and React Native DevTools go to Agents and **share one
workspace**: each new simulator joins the others. A simulator can't be resized,
so it keeps its size and takes only the width it needs, standing beside the
other windows, which get the rest.

Windows always snap to their tiles, as in Hyprland. Let go of a dragged window
and it snaps back; drop it on another window and the two swap places, even
across monitors. Resizing one by hand snaps it back too. A window that refuses
its size is retried, and only one that keeps refusing sits centred in its spot
instead, until its tile changes. A pass every five seconds puts back anything
that slipped.

A window keeps its place for as long as it's open, whatever its title becomes.
An app too busy to answer (a browser in the middle of a sign-in, say) is left
exactly where it is rather than being treated as closed.

Closing or minimizing a window takes its workspace with it: the area moves to
the nearest workspace of that category that still has a window, or gives its
space away. The bar only lists workspaces that have a window.

Windows in workspaces that aren't showing are parked just past a screen corner,
so switching is instant. An app whose windows are all parked is hidden, so
nothing peeks in from a corner, and it's shown again the moment one is needed.
A window only swaps places when you drag it onto another one; a click never
does. Fullscreen windows are left alone, and the bar and
dock stay out of their Space.

## Bar and dock

Each monitor's bar lists the categories on that monitor: the letter, the name,
and the workspaces that hold windows (minimized ones dimmer), with the current
workspace filled. Click a
category or a number to switch. The main screen also shows Rex status,
keep-awake, battery and the clock. Click the clock for Spacey's
menu. The macOS menu bar slides in when the pointer reaches the top edge.

The dock on the main screen shows the categories and the apps in the focused
category.

## Rex

Agents like Claude Code report their state to Rex through the
[Program Status Protocol](https://www.superlogical.com/rex/docs/build/program-status):
working, finished, blocked on a question or permission, or failed. Spacey
follows Rex's event stream.

- Option-` opens the inbox: panes that need you, then agents still working.
  Use the arrow keys and return, or press 1–9, to jump to the exact session, tab and pane.
- Option-Shift-` jumps straight to the most urgent pane.
- A toast appears when an agent blocks or fails while you're elsewhere, and the
  bar shows the waiting count.

## Keys

| Keys | Action |
| --- | --- |
| Option-letter | Bring that area forward: one category on one monitor. On a monitor showing one category at a time, this switches it |
| Option-letter, then 1–9 | That area's workspace, within about a second (a minimized window comes back) |
| Option-1 … 9 | Workspace of the focused category |
| Option-Shift-letter | Move the focused window into that area |
| Option-O | Show or hide the windows floating in Others |
| Option-Shift-1 … 9 | Move the focused window to a workspace (swapping with what's there) |
| Option-Control-letter | Put a category on the monitor you're on |
| Option-Control-S | This monitor: side by side, or one category at a time |
| Option-Tab | Next workspace with a window, in the focused category |
| Option-Space | Back to the previous category and workspace |
| Option-H / J / K / L | Focus left / down / up / right, across screens |
| Option-Shift-H / J / K / L | Swap with the window in that direction |
| Option-F | Show only this window (again to undo) |
| Option-S / Option-Shift-S | Stack / side by side within the category |
| Option-Q / Option-Shift-Q | Close the window / quit the app |
| Option-Comma | Set up Spacey: screens, categories, windows, shortcuts |
| Option-` / Option-Shift-` | Rex inbox / jump to the most urgent pane |
| Option-Control-Escape | Pause and put every window back |

## Config

Categories, profiles and workspaces are managed from the menu and saved in
`~/Library/Application Support/Spacey/desktop.json`.
`~/.config/spacey/config.json` is optional:

```json
{
  "gap": 10,
  "dock": true,
  "categories": [
    { "id": "agents", "name": "Agents", "letter": "a", "icon": "terminal.fill", "color": "#5B8CFF",
      "apps": ["com.superlogical.rex", "com.mitchellh.ghostty"] }
  ]
}
```

Leave `categories` out to let Spacey and Apple Intelligence manage them. When
it's set, it replaces them. `icon` is an SF Symbol name. Letters H, J, K, L, F,
S and Q are taken by other keys.

Scripts can drive Spacey with URLs: `spacey://focus/browser`,
`spacey://workspace/browser/2`, `spacey://move/comms`, `spacey://solo`,
`spacey://others`, `spacey://pause`, `spacey://resume`, `spacey://reload`, `spacey://inbox`, `spacey://add/browser/2` and
`spacey://remove/browser/2` (screens counted left to right), `spacey://restore`,
`spacey://jump`, `spacey://awake`. `~/Library/Application
Support/Spacey/status.json` reports the current state.

## Build and install

Requires macOS 26 and Swift 6.2 (Xcode or the Command Line Tools).

```sh
swift run SpaceyChecks            # regression checks
bash scripts/build-app --install  # builds and installs ~/Applications/Spacey.app
```

The build is signed with your Apple Development identity when one exists, so
the Accessibility permission survives rebuilds. Spacey starts managing
windows as soon as it has that permission. It waits while AeroSpace is
running.

## How it works

Spacey uses public APIs only: Accessibility, AppKit, Carbon hotkeys, IOKit
power assertions and Foundation Models. It uses no private SkyLight calls,
needs no SIP changes, and doesn't create Mission Control Spaces. Moves briefly
turn off `AXEnhancedUserInterface` so Chrome and Electron windows don't
animate.

`WorkspaceCore` holds the pure logic (categories, workspaces, profiles, tiling,
parking and the Rex board), and that's what the checks exercise. `Sources/Spacey` is
the app.

State lives in `~/Library/Application Support/Spacey/desktop.json`. It's
written atomically, and a file that can't be read is never overwritten.

## License

MIT
