-- tests/fixtures/Layoutfile.lua
-- Fixed fixture for tests/test.lua. Don't edit this to match your own dev
-- setup -- the top-level Layoutfile.lua is for that; this one's shape is
-- hardcoded into the test assertions.

return {
  name = "webapp",

  args = {
    project = { type = "string", required = true },
    branch  = { type = "string", default = "main" },
    root    = { type = "string", default = "{{home}}/src/{{project}}" },
  },

  session = { label = "{{project}}" },

  windows = {
    {
      label = "main",
      layout = { "horizontal", 0.6,
        {
          block = "editor",
          label = "editor",
          cwd = "{{root}}",
          command = { "nvim", "." },
        },
        { "vertical", 0.5,
          {
            block = "server",
            label = "server",
            cwd = "{{root}}",
            command = { "npm", "run", "dev" },
            ready = { app = "vite", state = "idle" },
          },
          {
            block = "logs",
            label = "logs",
            cwd = "{{root}}",
            command = { "tail", "-f", "dev.log" },
          },
        },
      },
    },
    {
      label = "ops",
      layout = { block = "shell", label = "shell", cwd = "{{root}}" },
    },
  },
}
