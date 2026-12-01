<p align="center">
  <img src="assets/icon.svg" alt="Layout icon" width="112" height="112">
</p>

<h1 align="center">rex-layout</h1>

<p align="center">Save a <a href="https://www.superlogical.com/rex/docs/">Rex</a> session's layout. Rebuild it when there's nothing to attach to.</p>

<p align="center">
  <img src="assets/demo.gif" alt="Layout rebuilding a session from a Layoutfile after it's gone">
</p>

Layout is a small tool for [Rex](https://www.superlogical.com/rex/docs/). It saves a recipe for how a session was put together (panes, commands, working directories) and replays it when the session has to be built again.

Most of the time you don't need it. If the session is already there, Rex attaches the second client and there is no need for Layout because Rex already handles arranging the UI. 

The recipe only matters when there's nothing to attach to: the first run, a different server, a session that got lost, or a CI job where an agent starts from scratch. Because the recipe is just a file, you can check it into the project repo: anyone who clones it and runs Layout gets the same panes, commands, and working directories without difficult setup.

## What it does

Say you keep a `Layoutfile.lua` in your repo (there's a full one below). It describes a `webapp` window with an editor beside a dev server and a log tail. 

Running the following command builds it:

```sh
rex do up.lua project=webapp
```

What you get:

```text
┌───────────────┬─────────────────┐
│               │ npm run dev     │
│    nvim .     ├─────────────────┤
│               │ tail -f dev.log │
└───────────────┴─────────────────┘
```

The `server` block in that file has a readiness gate:

```lua
ready = { app = "vite", state = "idle" }
```

`npm run dev` starts Vite, the dev server. That line tells Layout to wait until Vite reports `idle` before it is done. It listens for that status event from Rex's terminal instead of sleeping for a guess. Then it saves the recipe against the new session, so you can see later what it was built from. ([`examples/ready-gate.lua`](examples/ready-gate.lua) shows a gate on its own.)

Next day: you're on a different machine with no `webapp` session, or the old one got lost and a CI job is starting from scratch. Same command:

```sh
rex do up.lua project=webapp
```

There's nothing to attach to, so Layout builds the same window again from the same file. If a session does exist, Rex attaches you to it and Layout does nothing.

## Install

### Option A: default location, no configuration

```sh
curl -fsSL https://raw.githubusercontent.com/jteer/rex-layout/main/install.sh | bash
rex config reload      # on the machine running the Rex server
```

`install.sh` fetches the latest tagged release from GitHub into `~/.config/rex/layout` (or `$LAYOUT_ROOT`, if set) and appends the init snippet to `~/.config/rex/init.lua`, skipping the append if it's already there, so it's safe to re-run. It backs up `init.lua` first and runs `rex config check` for you. No keybinding is added unless you set `LAYOUT_KEYBIND`, e.g. `LAYOUT_KEYBIND=shift+cmd+s ./install.sh`. One catch: `rex config reload` is refused over a remote connection, so run it on the machine hosting the Rex server.

To install a specific release instead of the latest, pass the tag:

```sh
./install.sh v0.1.0
# or: LAYOUT_VERSION=v0.1.0 ./install.sh
```

### Updating

Re-run `install.sh`: it always does a fresh fetch and replaces whatever is in `$LAYOUT_ROOT`. With no argument it gets the latest tag; pass a tag to move to (or pin) a specific release. The installed version is recorded in `$LAYOUT_ROOT/.version`.

### Option B: keep this repo in place

There are two processes here and they don't share an environment, which is the part that trips people up.

1. **The server.** `~/.config/rex/init.lua` is read by the Rex server that's already running. It was started outside your shell, so it never sees your shell profile. Set `layout_dir` in the snippet to the absolute path of this repo. Exporting `LAYOUT_ROOT` in your shell won't reach it.
2. **The CLI.** `rex do up.lua` and the other scripts run in your shell. Run them from the project root, where `./?.lua` finds the modules. From anywhere else, export `LAYOUT_ROOT` in your shell profile:

```sh
export LAYOUT_ROOT=/absolute/path/to/layout
```

Terminals opened by Rex have `REX_BIN_DIR` at the front of `PATH`, so `rex` is there. In a shell Rex didn't open, check `command -v rex`; set `REX` to the binary's absolute path if that comes up empty.

```sh
REX="$(command -v rex)"
"$REX" whoami --json
```

Environment variables:

| Variable | Meaning |
| --- | --- |
| `LAYOUT_ROOT` | Where the `layout/` modules live. The CLI scripts use it for `package.path`; by default it's this project's own directory, worked out at runtime. |
| `LAYOUT_STAMPS` | Exact path of the recipe store. Overrides everything else. |
| `LAYOUT_ARGS` | JSON args for plain Lua runs of `check.lua`. |

The stamp file defaults to `<project>/stamps.json`, worked out from `layout/provenance.lua`'s own location. That's deliberate: the palette action inside the server and the scripts in your shell land on the same file without any configuration. `LAYOUT_ROOT` has nothing to do with stamps. The directory gets created on the first write.

## Creating a Layoutfile

Execute the following command to save a layoutfile.

```sh
rex do capture.lua scope=window format=lua path=Layoutfile.lua

# save the whole session as JSON (valid YAML), no file written
rex do capture.lua scope=session format=json path=- --json | jq -r .spec > Layoutfile.json
```

The same thing is available from Rex's command palette, under the `layout_capture` action (see Keybindings, below, to bind it to a key):

```sh
rex do layout_capture scope=window format=lua path=Layoutfile.lua
```

`path=-` writes no file. It returns the recipe text in the result, so a `rex do` script (running locally, where the CLI is) can redirect it to your laptop. Actions from `init.lua` run on the server, though, so a file saved from the palette lands on the server's disk. On a remote server that difference matters.

This comes down to a limitation in Rex itself, and it's why Layout works around it with a provenance stamp. When `capture` reads a live session back into a Layoutfile, Rex only gives it structural info: the pane layout, labels, cwd, flavor. There's no API that reports what command is currently running in a pane. So if a pane is running `npm run dev`, capture can't see that — it just sees "a shell is here" and writes the block back as a plain interactive shell, with a warning. Capturing a live session is always best-effort and lossy for commands; capturing a session `up.lua` stamped at creation is exact, because by then the real recipe is already saved.

## Usage

```sh
# validate a Layoutfile, no changes (works with plain lua too)
rex do check.lua project=webapp

# create the session and stamp the recipe
rex do up.lua project=webapp

# headless, for CI and agents: no prompts are shown
rex do up.lua spec=/path/to/Layoutfile.lua project=webapp timeout=60

# inspect the stamped recipe and drift
rex do status.lua
```

Every prompt can be skipped by passing the argument instead. `format`, `scope`, `path` and `name` are all optional. If there's no app around to show a prompt, Layout warns and uses the default. Prompts need control API revision 17.

`status.lua` is also available from Rex's command palette, under the `layout_status` action (see Keybindings, below, to bind it to a key).

### Keybindings

Layout registers two actions, both runnable from Rex's command palette by title or by name with `rex do`:

| Action | Title | Does |
| --- | --- | --- |
| `layout_capture` | Layout: Save Session as Recipe... | Write the current window or whole session to a Layoutfile. |
| `layout_status` | Layout: Show Recipe | Show the recipe stamped on this session at creation time. |

Neither is bound to a key by default, add what you want in `~/.config/rex/init.lua`, after the `require("layout.actions").register()` line:

```lua
rex.bind("<key>", "layout_capture")
rex.bind("<key>", "layout_status")
```

Then `rex config check && rex config reload` on the machine hosting the Rex server. If you installed with `install.sh`, re-running it with `LAYOUT_KEYBIND=<key>` set does the `layout_capture` bind for you (see Install, above).

Outside a Rex terminal there's no `REX_SESSION`, so `capture.lua`, `status.lua` and the palette actions fall back to the first session on the server. You can point them somewhere else with `session=`: a full ID, a label, a 1-based position, or a short ID suffix. The API won't let you read the view until the connection is attached, so capture does that first.

## Layoutfile format

A Layoutfile can be written as a Lua table or JSON object.

```lua
return {
  name = "webapp",

  args = {
    project = { type = "string", required = true },
    root    = { type = "string", default = "{{home}}/src/{{project}}" },
  },

  session = { label = "{{project}}" },

  windows = {
    {
      label = "main",
      layout = {
        "horizontal", 0.6,
        { block = "editor", cwd = "{{root}}", command = { "nvim", "." } },
        {
          "vertical", 0.5,
          {
            block = "server",
            cwd = "{{root}}",
            command = { "npm", "run", "dev" },
            ready = { app = "vite", state = "idle" },
          },
          { block = "logs", cwd = "{{root}}", command = { "tail", "-f", "dev.log" } },
        },
      },
    },
  },
}
```


The top level:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| name | string | no | identifies the spec; falls back to session label and provenance if `session.label` isn't set |
| args | object | no | declares the args this Layoutfile accepts; keyed by arg name, see "An arg declaration" below |
| session | object | no | `{ label = "..." }`; the label can be templated, e.g. `"{{project}}"` |
| windows | array | yes, unless `layout` is set | one or more window entries, see below ([`examples/multi-window.lua`](examples/multi-window.lua) shows two) |
| layout | split or block | no | shorthand for a single `"main"` window, instead of `windows` |

A `window` entry:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| label | string | no | tab name; also accepted as `window_label`; defaults to `"window-N"` |
| layout | split or block | yes | also accepted as `root` |

A `split`, shorthand `{ "horizontal"|"vertical", ratio, before, after }`:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| direction | `"horizontal"` or `"vertical"` | yes | first position in the shorthand form |
| ratio | number, 0 to 1 | no (default `0.5`) | share of space given to `before` |
| before | split or block | yes | |
| after | split or block | yes | |

A `block`:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| block | string | yes | name for this block; shows up in warnings and `ready`-gate messages |
| label | string | no | shown in the UI |
| flavor | string | no | which block type to start; leave it out for an ordinary terminal |
| cwd | string | no | starting directory |
| command | array of strings | no | leave it out for an interactive shell |
| options | object | no | passed straight through to the block flavor, e.g. `{ exit = { on_completion = false } }` to keep the pane open after its command exits ([`examples/keep-pane-open.lua`](examples/keep-pane-open.lua)) |
| ready | object | no | a gate like `{ app = "...", state = "..." }`; see below |

A `ready` gate waits on `terminal.program_status_changed` rather than sleeping. `up.lua` polls `com.superlogical.terminal.program_status` first so it doesn't miss a status that fired early. A gate that never matches gives you `status = "degraded"` with the block names instead of hanging.

Lua Layoutfiles run in a sandbox without the `rex` global. For templates you don't trust, stick to JSON.

An arg declaration:

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| type | one of `string`, `number`, `integer`, `boolean`, `object`, `array`, `any` | yes | a trailing `?`, e.g. `"string?"`, makes the arg optional instead of setting `optional` separately |
| required | boolean | no | fails `up.lua`/`check.lua` with a clear error if the arg is missing and has no `default` |
| optional | boolean | no | same effect as the `?` suffix on `type` |
| default | value, or a `{{...}}` template string | no | used when the arg isn't passed on the command line |

More Layoutfiles, each showing one piece in isolation (a minimal spec, nested splits, arg handling, the JSON form), are in [`examples/`](examples/).

### Template variables

`{{name}}` placeholders can appear anywhere a string is expected in the Layoutfile — `cwd`, `command`, `session.label`, an arg's own `default` — and get substituted when the file is loaded. A name resolves, in order, to:

1. **A value you passed on the command line.** `rex do up.lua project=webapp root=/path` sets `{{project}}` and `{{root}}`.
2. **An arg's `default`**, if you didn't pass that arg. Defaults can themselves contain `{{...}}`, as `root`'s does above — but only one level deep: `root`'s default can reference `{{project}}` because `project` is already a plain value by the time `root` is resolved, but a chain of three defaults referencing each other won't fully resolve.
3. **A built-in**: `{{home}}` and `{{user}}` come from the environment (`$HOME`, `$USER`), and `{{cwd}}` is the directory you ran `rex do` from. You never set these yourself.

A placeholder that resolves to nothing is left in the text as-is (`{{typo}}`), and `up.lua`/`check.lua` report it as a warning instead of failing outright — so a bad variable name shows up as "Unresolved placeholder" rather than a cwd like `/Users/jared/src/{{project}}`.

If you want a block at a fixed path that isn't templated at all, just write it literally instead of through an arg: `cwd = "/Users/jared/Projects/weekend/layout"`.

## How capture works

`capture` walks `session.view`. A window's layout lives in the tiled layer as a tree of leaf nodes (`{ rect, block_id }`) and split nodes (`{ rect, split: { direction, ratio, before, after } }`). Labels, flavors and creators sit in a separate `blocks[]` array on that same layer, so capture joins them back by `block_id`. Working directories come from `com.superlogical.terminal.pwd`, which reports `file://host/path` and needs an explicit `session_id` in Lua. Any drift from the stamped recipe goes into the output as warnings.

**Rex doesn't expose the command a block was started with.** (Yet, anyway; there's no documented call for it.) `session.view` describes structure, not content, so a captured Layoutfile keeps the layout, labels, cwd and flavor but turns any block with an unrecoverable command into a plain interactive shell, and says so in a warning. That's exactly why `up.lua` stamps the real recipe at creation: capture reads it back when there is one. Without a stamp you get a best-effort, honestly degraded document.

All that shape wrangling lives in `layout/capture.lua`.

## Compatibility

Tested against Rex `0.1.0-preview.21` (api revision 18).

## Tests

```sh
cd /path/to/layout
luajit tests/test.lua
```

`tests/test.lua` exercises every module against a fake `rex` global, no server needed. For a check against a real server, `tests/integration.sh` creates a disposable session, drives it through the scripts and the `layout_capture`/`layout_status` actions, and tears it down:

```sh
cd /path/to/layout
tests/integration.sh
```

It needs `rex` connected to a server with the actions registered (see above) and `jq`.
