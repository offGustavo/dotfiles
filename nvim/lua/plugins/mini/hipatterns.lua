return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    hipatterns = {},
    config_hooks = {
      function()
        require("mini.hipatterns").setup({
          highlighters = {
            -- fixme = { pattern = "FIXME", group = "MiniHipatternsFixme" },
            -- hack = { pattern = "HACK", group = "MiniHipatternsHack" },
            -- todo = { pattern = "TODO", group = "MiniHipatternsTodo" },
            -- note = { pattern = "NOTE", group = "MiniHipatternsNote" },
            -- perf = { pattern = "PERF", group = "MiniIconsPurple" },
            hex_color = require("mini.hipatterns").gen_highlighter.hex_color(),
          },
        })
      end,
    },
  },
}
