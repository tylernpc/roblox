# Competitive Lifts

Roblox lifting simulator. Code is synced into Studio with [Rojo](https://rojo.space).

## Layout

| Folder | Studio location |
|---|---|
| `src/shared` | ReplicatedStorage |
| `src/server` | ServerScriptService |
| `src/client` | StarterPlayer.StarterPlayerScripts |
| `src/vendor/ProfileStore.luau` | ServerScriptService.ProfileStore |
| `tools/` | ServerStorage.Tools (Studio-only scripts, run from the Command Bar with `require(game.ServerStorage.Tools.<Name>:Clone())`) |

3D assets (Creator Store trees, rocks, park props) are not in this repo: they live in the place file under `ServerStorage.Assets` (credits in that folder's `Credits` attribute). The map builders use them when present and fall back to plain parts otherwise.

File suffix sets the script type: `.server.lua` = Script, `.client.lua` = LocalScript, plain `.lua`/`.luau` = ModuleScript.

## Setup

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder (installs the Rojo version pinned in `rokit.toml`).
2. Install the Rojo Studio plugin: `rojo plugin install`.
3. Run `rojo serve`, then in Studio: Plugins → Rojo → Connect.
