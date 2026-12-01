# Examples

Each file is a standalone Layoutfile, runnable from the project root. The root [`Layoutfile.lua`](../Layoutfile.lua) is the full-featured one referenced in the main README; these show individual pieces in isolation.

| File | Shows |
| --- | --- |
| [`minimal.lua`](minimal.lua) | The smallest useful spec: one window, one block, no args. |
| [`nested-splits.lua`](nested-splits.lua) | A 2x2 grid, splits nested two levels deep. |
| [`with-args.lua`](with-args.lua) | Required, optional (shorthand `"type?"`), typed, and interpolated-default args. |
| [`json-recipe.json`](json-recipe.json) | The same format as plain data, for templates you don't want to execute. |
| [`ready-gate.lua`](ready-gate.lua) | A `ready` gate: wait for a status event (Vite going `idle`) instead of sleeping. |
| [`multi-window.lua`](multi-window.lua) | Two windows (tabs) in one session. |
| [`keep-pane-open.lua`](keep-pane-open.lua) | `options` passed through to a block, to keep the pane open after its command exits. |

Validate one without creating anything:

```sh
rex do check.lua spec=examples/minimal.lua
```

Build it for real:

```sh
rex do up.lua spec=examples/nested-splits.lua
rex do up.lua spec=examples/with-args.lua project=demo
rex do up.lua spec=examples/ready-gate.lua
rex do up.lua spec=examples/multi-window.lua
rex do up.lua spec=examples/keep-pane-open.lua
```
