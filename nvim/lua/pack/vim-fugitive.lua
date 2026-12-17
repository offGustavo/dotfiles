vim.g.fugitive_legacy_commands = true
vim.pack.add({
  "https://github.com/tpope/vim-fugitive",
})
vim.keymap.set("n", "<M-G>", ":Git<Cr>")

