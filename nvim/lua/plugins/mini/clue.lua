return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    clue = {},
    config_hooks = {
      function()
        require("mini.clue").setup({
          triggers = {
            -- Text objects (Visual and Operator-pending modes)
            { mode = { "x", "o" }, keys = "i" },
            { mode = { "x", "o" }, keys = "a" },

            -- Leader triggers
            { mode = { "n", "x" }, keys = "<Leader>" },
            { mode = { "n", "x" }, keys = "<localleader>" },

            -- { mode = { "n", "x" }, keys = "<C-c>" },
            -- `[` and `]` keys
            { mode = "n", keys = "[" },
            { mode = "n", keys = "]" },

            -- Built-in completion
            { mode = "i", keys = "<C-x>" },

            -- `g` key
            { mode = { "n", "x" }, keys = "g" },

            -- Marks
            { mode = { "n", "x" }, keys = "'" },
            { mode = { "n", "x" }, keys = "`" },

            -- Registers
            { mode = { "n", "x" }, keys = '"' },
            { mode = { "i", "c" }, keys = "<C-r>" },

            -- Window commands
            { mode = "n", keys = "<C-w>" },

            -- more keys
            { mode = { "n", "x" }, keys = "c" },
            { mode = { "n", "x" }, keys = "d" },
            { mode = { "n", "x" }, keys = "z" },
            { mode = { "n", "x" }, keys = "Z" },
            { mode = { "n", "x" }, keys = "s" },
            { mode = { "n", "x" }, keys = "S" },
          },
          clues = {
            -- Enhance this by adding descriptions for <Leader> mapping groups
            require "mini.clue".gen_clues.square_brackets(),
            require "mini.clue".gen_clues.builtin_completion(),
            require "mini.clue".gen_clues.g(),
            require "mini.clue".gen_clues.marks(),
            require "mini.clue".gen_clues.registers({
              show_contents = true,
            }),
            require "mini.clue".gen_clues.windows({
              submode_move = true,
              submode_navigate = true,
              submode_resize = true,
            }),
            require "mini.clue".gen_clues.z(),
            { mode = "n", keys = "<Leader>b", desc = "+Buffer" },
            { mode = "n", keys = "<Leader>s", desc = "+Search" },
            { mode = "n", keys = "<Leader>f", desc = "+Find" },
            { mode = "n", keys = "<Leader>g", desc = "+Git" },
            { mode = "n", keys = "<Leader>gc", desc = "+Commit" },
            { mode = "n", keys = "<Leader>c", desc = "+Code" },
            { mode = "n", keys = "<Leader>u", desc = "+Ui" },
            -- TODO: improve this
            { mode = "n", keys = "<Leader>a", desc = "+Align" },
            { mode = "n", keys = "<Leader>o", desc = "+Other" },
            { mode = "n", keys = "<Leader>t", desc = "+Terminal" },
            { mode = "n", keys = "<Leader>r", desc = "+Replace" },
            { mode = "n", keys = "<Leader>n", desc = "+Notes" },
            { mode = "n", keys = "<Leader>h", desc = "+Harpoon" },
            { mode = "n", keys = "<Leader><Tab>", desc = "+Tabs" },
            { mode = "n", keys = "<Leader>l", desc = "+Location List" },
            { mode = "n", keys = "<Leader>L", desc = "+Log" },
            { mode = "n", keys = "<Leader>q", desc = "+Quickfix/Quit" },
          },
        })
      end,
    },
  },
}
