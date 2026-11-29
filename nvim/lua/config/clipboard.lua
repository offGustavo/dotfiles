local keys = {
  paste = {
    normal = { "<C-S-v>", "<S-Insert>", "<leader>p", "<D-v>" },
    insert = { "<C-S-v>", "<S-Insert>", "<D-v>" },
  },
  copy = { "<C-S-c>", "<C-Insert>", "<leader>y", "<D-c>" },
  cut = { "<C-S-x>", "<S-Del>", "<leader>d", "<D-x>" },
}

map {
  { keys.paste.normal, '"+p', mode = { "x", "n" }, desc = "Paste from system clipboard" },
  { keys.paste.insert, "<C-r>+", mode = "i", desc = "Paste from system clipboard" },
  { keys.paste.insert, '<C-\\><C-o>"+p', mode = "t", desc = "Paste from system clipboard" },
  { keys.copy, '"+y', mode = { "n", "x" }, desc = "Copy to system clipboard" },
  { keys.cut, '"+d', mode = { "n", "x" }, desc = "Cut to system clipboard" },
  { "<leader>x", '"_d', mode = { "n", "x" }, desc = "Delete to black hole register" },
  { "<leader>xx", '"_dd', mode = "n", desc = "Delete to black hole register" },
  { "<leader>X", '"_dP', mode = { "x" }, desc = "Paste without copy to clipboard" },
  { "<leader>R", '"_d"+P', mode = { "x" }, desc = "Paste from system clipboard without copy to clipboard" },
}
