vim.keymap.set("i", { "<M-S-[>", "<C-Up>" }, "<C-o>{", { noremap = true, silent = true })
vim.keymap.set("i", { "<M-S-]>", "<C-Down>" }, "<C-o>}", { noremap = true, silent = true })
vim.keymap.set({ "n", "x" }, { "<M-S-[>", "<C-Up>" }, "{", { noremap = true, silent = true })
vim.keymap.set({ "n", "x" }, { "<M-S-]>", "<C-Down>" }, "}", { noremap = true, silent = true })
vim.keymap.set("i", "<M-S-,>", "<C-o>gg", { noremap = true, silent = true })
vim.keymap.set("i", "<M-S-.>", "<C-o>G", { noremap = true, silent = true })
vim.keymap.set({ "n", "x" }, "<M-S-,>", "gg", { noremap = true, silent = true })
vim.keymap.set({ "n", "x" }, "<M-S-.>", "G", { noremap = true, silent = true })
vim.keymap.set({ "c", "i" }, "<C-a>", "<home>")
vim.keymap.set({ "c", "i" }, "<C-e>", "<end>")
vim.keymap.set({ "i" }, "<C-p>", "<Up>")
vim.keymap.set({ "i" }, "<C-n>", "<Down>")
vim.keymap.set({ "c", "i" }, "<C-f>", "<Right>")
vim.keymap.set({ "c", "i" }, "<C-b>", "<Left>")
vim.keymap.set({ "c", "i" }, "<M-f>", "<C-right>")
vim.keymap.set({ "c", "i" }, "<M-b>", "<C-left>")
vim.keymap.set({ "c", "i" }, "<C-d>", "<del>")
vim.keymap.set({ "c", "i" }, "<M-Bs>", "<C-w>")
vim.keymap.set({ "c", "i" }, "<C-y>", [[<C-r>"]])
vim.keymap.set("c", "<C-g>", "<Esc>")
vim.keymap.set("c", "<M-d>", "<C-del>", { silent = true })
vim.keymap.set("c", "<C-o>", "<C-f>")
vim.keymap.set("i", "<Tab>", "<C-t>")
vim.keymap.set("i", "<S-Tab>", "<C-d>")
vim.keymap.set("i", "<C-a>", "<Home>")
vim.keymap.set("i", "<C-e>", "<End>")
vim.keymap.set("i", "<C-f>", "<right>")
vim.keymap.set("i", "<M-f>", "<C-right>")
vim.keymap.set("i", "<M-b>", "<C-left>")
vim.keymap.set("i", "<C-d>", "<Del>")
vim.keymap.set("i", "<M-d>", "<C-o>de")
vim.keymap.set("i", "<C-k>", "<C-o>D")
vim.keymap.set("i", "<C-c><C-k>", "<C-k>")
-- vim.keymap.set("i", "<C-/>", "<C-o>u")
vim.keymap.set("i", "<M-/>", "<C-n>")
-- vim.keymap.set("<C-x><C-f>", ":e<space>", { desc = "<emacs> Find file" })
-- vim.keymap.set( "<C-x>d", ":e.<Cr>", { desc = "<emacs> Open Dir" })
-- vim.keymap.set("<C-x>b", ":b<space>", { desc = "<emacs> Swtich Buffer" })

vim.keymap.set({ "n", "x", "i" }, "<M-S-l>", function()
  local mode = vim.fn.mode()
  if mode == "i" then
    -- print(mode)
    return "<Esc>V"
  elseif mode == "n" then
    -- print(mode)
    return "V"
  elseif mode == "V" or mode == "v" or mode == "x" then
    -- print(mode)
    return "j0"
  end
  -- print("other" .. mode)
end, {
  desc = "Sel Line (emacs)",
  expr = true,
  silent = true,
})

vim.keymap.set({ "n", "x", "i" }, "<M-S-h>", function()
  local mode = vim.fn.mode()
  if mode == "i" then
    return "<Esc>vap"
  elseif mode == "n" then
    return "vap"
  elseif mode == "V" or mode == "v" or mode == "x" then
    return "ap"
  end
end, {
  desc = "Sel Paragraph(emacs)",
  expr = true,
  silent = true,
})

vim.keymap.set("i", "<C-t>", "<Esc>xhPla")

require("offGustavo.cedit").setup({ key = "<M-x>" })
