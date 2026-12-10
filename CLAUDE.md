# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

A Roblox game written in Luau, synced into Roblox Studio with Rojo, and run by Module Loader (`crusherfire/module-loader`). The only system so far is the example `WelcomeSystem`. There is no test framework set up yet.

## Toolchain

- **Rokit** (`rokit.toml`) pins the CLI tools: rojo 7.7.1, StyLua 2.6.0, selene 0.33.0, luau-lsp 1.70.1, lune 0.11.2. Run `rokit install` to get them.
- **pesde** (`pesde.toml`) is the package manager. Run `pesde install` to restore packages into `roblox_packages/` (game runtime deps), `lune_packages/` (dev tooling) and `luau_packages/`. These folders are generated, so don't hand-edit them.
- Runtime dependency: **Module Loader** (Wally `crusherfire/module-loader`, pinned `=4.0.1`). Require it from `@game/ReplicatedStorage/packages/ModuleLoader`.
- Runtime dependency: **Vide** (`centau/vide`), a reactive UI library. Require it from `ReplicatedStorage.packages.vide`.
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
