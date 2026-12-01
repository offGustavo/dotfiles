return {
  "folke/flash.nvim",
  ---@type Flash.Config
  opts = {},
  keys = {
    {
      "ë",
      function()
        require("flash").jump()
      end,
      mode = { "n", "x", "o" },
      desc = "Flash",
    },
    {
      "<M-f>",
      function()
        require("flash").jump()
      end,
      mode = { "n", "x", "o" },
      desc = "Flash",
    },
    {
      "ß",
      mode = { "n", "x", "o" },
      function()
        require("flash").treesitter()
      end,
      desc = "Flash Treesitter",
    },
    {
      "<M-s>",
      function()
        require("flash").treesitter()
      end,
      mode = { "n", "x", "o" },
      desc = "Flash Treesitter",
    },
    {
      "R",
      mode = { "o", "x" },
      function()
        require("flash").remote()
      end,
      desc = "Remote Flash",
    },
    -- { "<leader>T", function() require("flash").treesitter_search() end, mode = { "o", "x" }, desc = "Treesitter Search", },
    {
      "<C-s>",
      mode = { "c" },
      function()
        require("flash").toggle()
      end,
      desc = "Toggle Flash Search",
    },
    {
      "<c-space>",
      function()
        require("flash").treesitter({
          actions = {
            ["<c-space>"] = "next",
            ["<BS>"] = "prev",
          },
        })
      end,
      mode = { "n", "o", "x" },
      desc = "Treesitter Incremental Selection",
    },
  },
}
