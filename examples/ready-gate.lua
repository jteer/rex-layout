-- A readiness gate: Layout waits for a status event instead of sleeping.
-- Run with: rex do up.lua spec=examples/ready-gate.lua
return {
  name = "ready-gate",
  windows = {
    {
      label = "main",
      layout = {
        block = "server",
        label = "server",
        command = { "npm", "run", "dev" },
        ready = { app = "vite", state = "idle" },
      },
    },
  },
}
