--- Alias to vim.keymap.set
local MultiCursor = require("functions.multicursor")
--- Create custom ex command
--- @param cmd string
--- @param action string
local command = function(cmd, action)
  vim.cmd(string.format("command! %s %s", cmd, action))
end

command("MultiCursorAlign", "lua MultiCursor.actions.align()")

-- stylua: ignore start
vim.keymap.set("n", "<C-[>", function() MultiCursor.clear(0) end, { desc = "Clear MultiCursor" })
vim.keymap.set({ "n", "x" }, "<M-q>", function() MultiCursor.toggle(vim.pos.cursor()) end, { desc = "Add/Remove cursors" })
vim.keymap.set({ "n", "x" }, "<C-S-D>", function() MultiCursor.actions.expand_all() end, { desc = "Expand search" })
vim.keymap.set("n", "<C-S-J>", function() MultiCursor.actions.line_add(1) end, { desc = "Cursors: add below" })
vim.keymap.set("n", "<C-S-K>", function() MultiCursor.actions.line_add(-1) end, { desc = "Cursors: add above" })
vim.keymap.set({ "n", "x" }, "<C-n>", function() MultiCursor.actions.match_add(1) end, { desc = "Cursors: add match next" })
vim.keymap.set({ "n", "x" }, "<C-p>", function() MultiCursor.actions.match_add(-1) end, { desc = "Cursors: add match previous" })
vim.keymap.set({ "n", "x" }, "<M-n>", function() MultiCursor.actions.match_skip(1) end, { desc = "Cursors: skip match next" })
vim.keymap.set({ "n", "x" }, "<M-p>", function() MultiCursor.actions.match_skip(-1) end, { desc = "Cursors: skip match previous" })
-- vim.keymap.set({ "n", "x" }, "<C-m>", function() MultiCursor.actions.align() end, { desc = "Toggle lock cursor" })
