local set = function(lhs, rhs, mode, opts)
  vim.keymap.set(mode, lhs, rhs, opts)
end

local keys = {
  paste = {
    normal = { "<C-S-v>", "<S-Insert>", "<leader>p", "<D-v>" },
    insert = { "<C-S-v>", "<S-Insert>", "<D-v>" },
  },
  copy = { "<C-S-c>", "<C-Insert>", "<leader>y", "<D-c>" },
  cut = { "<C-S-x>", "<S-Del>", "<leader>d", "<D-x>" },
}

set(keys.paste.normal, '"+p',            { "x", "n" }, { desc = "Paste from system clipboard" })
set(keys.paste.insert, "<C-r>+",         "i",          { desc = "Paste from system clipboard" })
set(keys.paste.insert, '<C-\\><C-o>"+p', "t",          { desc = "Paste from system clipboard" })
set(keys.copy,         '"+y',            { "n", "x" }, { desc = "Copy to system clipboard" })
set(keys.cut,          '"+d',            { "n", "x" }, { desc = "Cut to system clipboard" })
set("<leader>x",       '"_d',            { "n", "x" }, { desc = "Delete to black hole register" })
set("<leader>xx",      '"_dd',           "n",          { desc = "Delete to black hole register" })
set("<leader>X",       '"_dP',           { "x" },      { desc = "Paste without copy to clipboard" })
set("<leader>R",       '"_d"+P',         { "x" },      { desc = "Paste from system clipboard without copy to clipboard" })
