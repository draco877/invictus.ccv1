# invictus

ESP + silent aim for Prison Life.

## Use it

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/draco877/invictus.ccv1/main/loader.luau"))()
```

That one line is all anyone needs. The loader downloads the menu library and the script,
caches them in the executor's workspace, and runs it.

To force fresh copies instead of the cached ones:

```lua
getgenv().InvictusUpdate = true
loadstring(game:HttpGet("https://raw.githubusercontent.com/draco877/invictus.ccv1/main/loader.luau"))()
```

**The repository has to be public for that line to work for anyone else.**
raw.githubusercontent.com will not serve a private repo without a token, and a token
pasted into a shared loader is a credential you have handed out.

## Updating

Files are cached on disk after the first run and are never re-fetched on their own.
That keeps startup free of network calls and means the script still works when GitHub
is unreachable — but it also means an existing user stays on the old build until they
run the `InvictusUpdate` line above. Pushing a fix and users having the fix are two
separate events.

`raw.githubusercontent.com` additionally serves the previous bytes for a few minutes
after a push.

## What's here

| Path | |
|---|---|
| `loader.luau` | the one-liner target: fetches, caches, runs |
| `invictus.luau` | the script |
| `invictusUI/` | menu library, renderer, and the image assets |

This repository contains **built output only**. The source is not published here.

## Controls

The menu opens with **RightShift**. ESP toggles on **F1**.
