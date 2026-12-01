vim.schedule(function()
  vim.keymap.set("n", "<leader>fY", ":Yazi<Cr>")
  require("offGustavo.Yazi.api").setup({
    enable_cmds = true,
    replace_netrw = false,
    ui = {
      border = "rounded",
      height = 0.9,
      width = 0.9,
      x = 0.5,
      y = 0.5,
    },
    keybindings = {},
  })
end)
