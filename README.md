# Simple Anti-Cheat (Roblox)

A small, server-side starter anti-cheat for Roblox games, written in Luau.
It is meant to be easy to read, easy to drop into any game, and safe for honest players with lag.

## What it checks

| Check | How |
|---|---|
| **Speed** | Compares how far a player moved between checks with what their `WalkSpeed` allows (plus a tolerance). |
| **Fly** | Flags players who stay in the air too long without falling. |
| **Teleport** | Flags a single huge jump in position between two checks. |
| **Remote spam** | Rate-limits how often a player can fire a RemoteEvent. |

Players are only punished after several flags in a row, and flags slowly decay, so one laggy moment never punishes a real player. Seated players (vehicles, chairs) are skipped.

## Install

1. In `ServerScriptService`, create a **Script** named `SimpleAntiCheat` and paste `src/SimpleAntiCheat.server.lua` into it.
2. Inside that script, create a **ModuleScript** named `Config` and paste `src/Config.lua` into it.
3. Play-test and watch the Output window (`Debug = true` prints every flag).

## Protecting your remotes

```lua
local AllowRemote = game.ServerScriptService.SimpleAntiCheat.AllowRemote

myRemote.OnServerEvent:Connect(function(player, ...)
	if not AllowRemote:Invoke(player, myRemote) then
		return -- too many calls, ignore
	end
	-- handle the event normally
end)
```

## Settings

Everything is in `Config.lua`: check interval, speed tolerance, max air time, teleport distance, flags before punishment, and punishment type (`"Rubberband"` or `"Kick"`).

## Notes

- Never trust the client: always validate remote arguments (types, ranges, ownership) on the server too.
- This is a starter project to show the basics. Bigger games need checks tailored to their own mechanics.

## License

MIT - free to use and modify.
