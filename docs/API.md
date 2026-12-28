# MatchViewerLog public API

MatchViewerLog exposes one global table, `MatchViewerLog`, so that other addons
can reuse its pet names and ordering, add information to its window, and read the
player's teams. This document describes `API_VERSION = 2`.

## Getting started

Declare MatchViewerLog in your `.toc`:

```
## Dependencies: MatchViewerLog
```

Use `## OptionalDeps: MatchViewerLog` instead if your addon also works without it.

```lua
local MVL = _G.MatchViewerLog
if not MVL or (MVL.API_VERSION or 1) < 2 then return end
```

All functions are plain functions: call them with a dot (`MVL.GetTeams()`), not a
colon. Call data functions at `PLAYER_LOGIN` or later: saved variables and the
Pet Journal are not ready when your files load. Registration functions
(`Register...`) can be called at load time.

Errors raised inside your callbacks for names, pet information, sorting, team
codes, team scripts and events are caught, so they do not break MatchViewerLog.
Callbacks of `RegisterRightPanelMode` are not protected.

## Pet names

| Function | Description |
| --- | --- |
| `GetPetDisplayName(petID)` | Name as MatchViewerLog shows it (nickname or species name, following the player's option). `nil` for an unknown pet. |
| `RegisterPetNameFormatter(fn)` | `fn(name, petID, speciesID)` returns a replacement name, or `nil` to keep it. `petID` is `nil` for pets the player does not own. Name sorting uses the returned text. |

```lua
MVL.RegisterPetNameFormatter(function(name, petID, speciesID)
    if MyAddonDB.marked[speciesID] then return "* " .. name end
end)
```

Formatted names appear in the pet list, the team cards and the XP queue.

## Pet order

| Function | Description |
| --- | --- |
| `GetSortModes()` | List of `{ key, label }`, built-in orders first. |
| `GetSortMode()` | Key of the current order. |
| `SetSortMode(key)` | Changes the player's order. Returns `false` for an unknown key. |
| `GetSortedPets(mode)` | Ordered list of `{ petID, speciesID, name, level, owned, favorite }`. `mode` is optional and does not change the player's setting. `nil` for an unknown key. |
| `RegisterPetSort(def)` | Adds an order: `def = { key, label, value = fn(petID, speciesID) }`, highest value first. |

Built-in keys: `level_name` (default), `level_rarity_name`, `rarity_name`, `name`,
`type_name`.

`GetSortedPets` reads the Pet Journal with its current filters and search text.
It walks the whole list, so do not call it every frame.

In every order, wrapped pets come first and favorites next. If the player enabled
the option, non-battle pets go last.

## Pet list

| Function | Description |
| --- | --- |
| `RegisterPetInfoProvider(fn)` | `fn(petID, speciesID)` returns a line of text shown under the pet name, or `nil`. |
| `RefreshPetList()` | Call when your data changed: the list is sorted and drawn again. |
| `GetSelectedPet()` | `petID` of the selected pet, or `nil`. |

## Events

```lua
MVL.On("TEAM_LOADED", function() end)
```

| Event | Arguments | When |
| --- | --- | --- |
| `TEAM_LOADED` | | A team was loaded into the three slots. |
| `TEAM_SAVED` | `teamID, categoryID` | A team was saved or moved. |
| `TEAMS_CHANGED` | | The list of teams changed. |
| `CATS_CHANGED` | | Categories changed. |
| `TEAM_NOTES_CHANGED` | `teamID` | Notes of a team were edited. |
| `PET_SELECTED` | | The selected pet changed. |
| `MVL_SORT_CHANGED` | `key` | The pet order changed. |
| `MVL_OPTIONS_CHANGED` | | An option changed. |
| `MVL_FRAME_SHOW` / `MVL_FRAME_HIDE` | | The window was shown or hidden. |

`RegisterWowEvent(event, fn, visibleOnly)` subscribes to a game event through
MatchViewerLog's event frame. With `visibleOnly = true`, `fn` runs only while the
window is shown.

## Teams

| Function | Description |
| --- | --- |
| `GetTeams()` / `GetTeam(id)` | Stored teams. Treat them as read only. |
| `GetCurrentTeam()` | Team in the three slots. |
| `SelectTeam(id)` | Loads a stored team. |
| `ResolveSlots(team)` | Pets actually deployed in the three slots, random slots resolved. Without argument: the current team. |
| `GetLevelingQueuePets()` | Pets of the XP queue. |
| `PickLevelingPet(used)` | Pet for an "XP" slot, skipping `used = { [petID] = true }`. |
| `PickRandomPetOfType(type, excluded, level, breeds)` | Best owned pet of a type. |
| `RANDOM_XP` | Value of a slot that picks from the XP queue. |

## Window

| Function | Description |
| --- | --- |
| `RegisterRightPanelMode(def)` | Adds a button under the right panel: `{ key, label, col = {r,g,b}, custom = true, onShow = fn(panel), onHide = fn(panel) }`. |
| `RegisterOptionControl(def)` | Adds a control under the options: `{ build = fn(parent) return frame end, sync = fn() }`. |
| `Button(parent, label, width, height)` | Button in the active theme. |
| `Picker(parent)` | Drop-down button in the active theme. |
| `SkinScrollBar(scrollFrame)` | Scroll bar in the active theme. |

## Team codes

| Function | Description |
| --- | --- |
| `RegisterExportHook(fn)` | `fn(payload, teamID)` adds data to an exported team. Only the `scriptBlob` string is carried by the code. |
| `RegisterImportHook(fn)` | `fn(payload, newTeamID)` reads it back. |
| `RegisterTeamScriptProvider(fn)` | `fn(teamID)` returns `true` if your addon has a script for the team. |
| `NotifyTeamsVisualChanged()` | Redraws the team list. |
| `RegisterStringImporter(fn)` | `fn(text)` returns a team payload for a foreign format, or `nil`. |
| `RegisterCategoryStringImporter(fn)` | Same for several teams: returns a list of payloads. |

## Compatibility

New versions only add functions, and `API_VERSION` increases
when they do. Anything not listed here is internal and can change at any time.
