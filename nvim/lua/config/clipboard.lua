local map = require("config.functions.map")
map {
  {
    { "<C-S-v>", "<S-Insert>", "<leader>p", "<D-v>" },
    '"+p',
    mode = { "x", "n" },
    desc = "Paste from system clipboard",
  },
  { { "<C-S-v>", "<S-Insert>", "<D-v>" }, "<C-r>+", mode = "i", desc = "Paste from system clipboard" },
  { { "<C-S-v>", "<S-Insert>", "<D-v>" }, '<C-\\><C-o>"+p', mode = "t", desc = "Paste from system clipboard" },
  {
    { "<C-S-c><C-S-c>", "<C-Insert><C-Insert>", "<leader>yy", "<D-c><D-c>" },
    '"+yy',
    mode = { "n", "x" },
    desc = "Copy line system clipboard",
  },
  { { "<C-S-c>", "<C-Insert>", "<leader>y", "<D-c>" }, '"+y', mode = { "n", "x" }, desc = "Copy to system clipboard" },
  { { "<C-S-x>", "<S-Del>", "<leader>d", "<D-x>" }, '"+d', mode = { "n", "x" }, desc = "Cut to system clipboard" },
  {
    { "<C-S-x><C-S-x>", "<S-Del><S-Del>", "<leader>d<leader>d", "<D-x><D-x>" },
    '"+dd',
    mode = { "n", "x" },
    desc = "Cut line system clipboard",
  },
  { "<leader>x", '"_d', mode = { "n", "x" }, desc = "Delete to black hole register" },
  { "<leader>xx", '"_dd', mode = "n", desc = "Delete to black hole register" },
  { "<leader>X", '"_dP', mode = { "x" }, desc = "Paste without copy to clipboard" },
  { "<leader>R", '"_d"+P', mode = { "x" }, desc = "Paste from system clipboard without copy to clipboard" },
}
