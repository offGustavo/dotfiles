return {
  "https://github.com/nvim-mini/mini.nvim",
  lazy = true,
  event = "VeryLazy",
  opts = {
  extra = {},
},
  config = function(_, opts)
    -- require("mini.statusline").setup()
    -- require("mini.tabline").setup()
    -- require("mini.statuscolumn").setup()

    -- require("mini.notify").setup()
    -- require("mini.jump").setup()
    -- require("mini.jump2d").setup()
    -- require("mini.sessions").setup({})



    -- require("mini.snippets").setup()

    -- vim.o.pumheight = 8
    -- require("mini.completion").setup()
    -- require("mini.cmdline").setup()

  end,
}
