-- Two windows (tabs) in one session: "main" and "ops".
-- Run with: rex do up.lua spec=examples/multi-window.lua
return {
  name = "multi-window",
  windows = {
    { label = "main", layout = { block = "shell", label = "shell" } },
    { label = "ops",  layout = { block = "shell", label = "shell" } },
  },
}
