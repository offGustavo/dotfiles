vim.schedule(function()
  vim.cmd.packadd("vim-fugitive")
  vim.g.fugitive_legacy_commands = true
  vim.keymap.set("n", "<M-G>", ":Git<Cr>")
end)
