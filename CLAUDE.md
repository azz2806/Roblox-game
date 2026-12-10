# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

A Roblox game written in Luau, synced into Roblox Studio with Rojo, and run by Module Loader (`crusherfire/module-loader`). The game is a bomb-throwing pet simulator: players train Power on benches, throw bombs down a long track of 20 biomes, and hatch a pet from every throw. There is no test framework set up yet.

## Toolchain

- **Rokit** (`rokit.toml`) pins the CLI tools: rojo 7.7.1, StyLua 2.6.0, selene 0.33.0, luau-lsp 1.70.1, lune 0.11.2. Run `rokit install` to get them.
- **pesde** (`pesde.toml`) is the package manager. Run `pesde install` to restore packages into `roblox_packages/` (game runtime deps), `lune_packages/` (dev tooling) and `luau_packages/`. These folders are generated, so don't hand-edit them.
- Runtime dependency: **Module Loader** (Wally `crusherfire/module-loader`, pinned `=4.0.1`). Require it from `@game/ReplicatedStorage/packages/ModuleLoader`.
- Runtime dependencies (all pinned in `pesde.toml`, required from `@game/ReplicatedStorage/packages/<Alias>`): **Vide** (Wally `centau/vide`, the only copy, so vide-charm shares it), **Charm**, **CharmSync**, **VideCharm**, and **UILabs** (stories only). **ProfileStore** is server-only and installs to `roblox_server_packages`, mounted at `ServerScriptService.ServerPackages`.
- Note: `pesde.toml` declares `lune = "^0.10.2"` under `[engines]`, but Rokit pins lune 0.11.2.

## Commands

```bash
rokit install                          # install pinned tools
pesde install                          # install packages
rojo serve                             # live-sync src/ into an open Studio place
rojo build -o "Roblox game.rbxlx"      # build a place file (gitignored)
rojo sourcemap default.project.json -o sourcemap.json   # regenerate the sourcemap for luau-lsp (gitignored)
selene src                             # lint (std = "roblox", from selene.toml)
stylua src                             # format
```

## Architecture

`default.project.json` maps the filesystem onto the Roblox DataModel:

| Filesystem                                | DataModel location                  |
|-------------------------------------------|-------------------------------------|
| `roblox_packages`                         | `ReplicatedStorage.packages`        |
| `src/ServerScriptService`                 | `ServerScriptService`               |
| `src/StarterPlayer/StarterPlayerScripts`  | `StarterPlayer.StarterPlayerScripts` |

Only two scripts run game code: `src/ServerScriptService/Start.server.luau` and `src/StarterPlayer/StarterPlayerScripts/Start.client.luau`. Each starts Module Loader with `USE_COLLECTION_SERVICE` on. Everything else is a ModuleScript under `src/ServerScriptService/Modules/Systems/<Category>/<Name>System/`, split into `SystemPackage/` and `Implementation/`, following the `roblox-dev:game-architecture` skill. The `Systems` folder carries the `LOAD_MODULE` tag and `RelocateToReplicatedStorage` in its `init.meta.json`. Server-only modules need `RelocateToServerScriptService: true` and client-only modules need `ClientOnly: true`, each in a `<Module>.meta.json`.

Rojo file-naming rules apply: `init.server.luau` / `init.client.luau` turn their folder into a Script / LocalScript, `*.server.luau` / `*.client.luau` become Scripts / LocalScripts, and plain `*.luau` files become ModuleScripts. The project file also sets Workspace (Baseplate, FilteringEnabled), Lighting and SoundService properties. Change those there, not in Studio, or `rojo serve` will overwrite them.

## Game layout

- `Modules/Catalogs` holds the game's data (bombs, biomes, pets, rarities, modifiers, benches, potions, store items, map layout) and `GameTypes` (the saved `PlayerData` shape). Most tuning lives here.
- `Modules/Utilities` holds `Signal`, `NumberFormat`, and `Screen` (screen size and input as Vide sources, plus the root UI scale).
- `Modules/Components` holds reusable Vide components (`Theme`, `Button`, `Panel`, `Card`, `PetCard`, `ModelPreview`, `ProgressBar`) that take everything through props. Avatars may use AnimationConstraint joints instead of Motor6D, so code that poses characters must handle both (see `TrainingClientService`).
- Pet models live in `PetSystem/SystemPackage/PetTypes/PetModels.rbxm`, one Model per pet named after its `PetCatalog` id. They come from Creator Store pack 129968854763101 and are pre-scaled, face -Z, have their pivot at the bottom center, and name their parts `Body` (and `Glow`). Rojo drops `PrimaryPart` from `.rbxm` files, so set `WorldPivot` instead. `PetVisual` tints them through `SurfaceAppearance.Color` for the Gold, Rainbow and Divine modifiers.
- Player data is server-owned (`Core/DataSystem`, ProfileStore) and reaches the client through CharmSync as `DataClientService.getData`. Update it only through `DataServerService:UpdateData`, cloning each table level you change: Charm freezes them.
- Multipliers come from `Core/MultiplierSystem`: each system registers a source, and the server publishes the totals as player attributes (`<Stat>Multiplier`). Stats include Distance, RuneLuck and Crit; the crit chance is `Crit - 1`, and a crit rep gives triple Power.
- Runes (`Progression/RuneSystem`, data in `Catalogs/RuneCatalog`): every 4 reps on a bench rolls one of that bench's 6 runes. Each distinct rune ever rolled adds its boosts once; duplicates do nothing.
- Leaderboards (`Progression/LeaderboardSystem`) draw on parts tagged `Leaderboard` whose `Board` attribute names a board registered in `_LeaderboardSetup`. The map builds them along the start area's back wall.
- Gifts and codes (`Economy/RewardSystem`, data in `Catalogs/RewardCatalog`): playtime gifts open during each session, a daily gift every 24 hours, and codes redeem once per player. Coin rewards are counted in throws' worth at the player's best biome, so they scale with progress.
- Auto Throw is free for members of the group in `Catalogs/CommunityCatalog.GROUP_ID` (`Social/CommunitySystem`). While the ID is 0, everyone gets it.
- UI lives in `Presentation/InterfaceSystem`. `Implementation/Views` are props-only views (each has a story); `Implementation/_InterfaceSetup` holds the thin wrappers that connect views to game state and mounts them. `InterfaceClientService` tracks the open panel.
- Stories live in `src/ServerScriptService/Stories` (Studio-only, never loaded by the game). Every component and view gets a story in the same change.
- `selene.toml` allows `mixed_table`, since Vide's `create` tables mix properties and children.
- In Studio, gamepasses and products whose ID in `StoreCatalog` is 0 are granted directly when bought, for testing.
