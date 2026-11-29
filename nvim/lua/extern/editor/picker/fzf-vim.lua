return {
  "https://github.com/junegunn/fzf.vim",
  enable = false,
  lazy = true,
  event = "VeryLazy",
  dependencies = "junegunn/fzf",
  keys = {
    { "<M-.>", ":Files<CR>" },
    {
      "<leader>fc",
      function()
        vim.cmd("Files " .. vim.fn.stdpath("config"))
      end,
    },

    { "<M-/>", ":Rg<CR>" },
    { "<leader>sg", ":Rg<CR>" },
    { "<leader>sb", ":BLines<CR>" },

    { "<M-,>", ":Buffers<CR>" },
    { "<leader>bs", ":Lines<CR>" },

    { "<leader>sh", ":Help<CR>" },
  },
}
