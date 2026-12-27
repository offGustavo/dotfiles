return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    move = {
      mappings = {
        -- Move visual selection in Visual mode. Defaults are Alt (Meta) + hjkl.
        left = "",
        right = "",
        down = "<C-S-j>",
        up = "<C-S-k>",
      },
      -- Options which control moving behavior
      options = {
        -- Automatically reindent selection during linewise vertical move
        reindent_linewise = true,
      },
    },
  },
}
