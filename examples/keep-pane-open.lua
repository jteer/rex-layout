-- options passed through to the block: keep the pane open after its
-- command exits, instead of closing it.
-- Run with: rex do up.lua spec=examples/keep-pane-open.lua
return {
  name = "keep-pane-open",
  windows = {
    {
      label = "main",
      layout = {
        block = "build",
        label = "build",
        command = { "sh", "-c", "echo done" },
        options = { exit = { on_completion = false } },
      },
    },
  },
}
