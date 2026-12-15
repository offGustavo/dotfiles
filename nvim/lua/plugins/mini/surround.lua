return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    surround = {
      mappings = {
        add = "ys",
        delete = "ds",
        find = "",
        find_left = "",
        highlight = "",
        replace = "cs",

        -- Add this only if you don't want to use extended mappings
        suffix_last = "",
        suffix_next = "",
      },
      search_method = "cover_or_next",
    },
    config_hooks = {
      function()
        -- Remap adding surrounding to Visual mode selection
        vim.keymap.del("x", "ys")
        vim.keymap.set("x", "S", [[:<C-u>lua MiniSurround.add('visual')<CR>]], { silent = true })
        -- Make special mapping for "add surrounding for line"
        vim.keymap.set("n", "yss", "ysl", { remap = true })
      end,
    },
  },
}
