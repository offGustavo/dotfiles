vim.o.clipboard = "unnamed,unnamedplus"
vim.o.readonly = true
vim.o.laststatus = 0
vim.o.number = false
vim.o.relativenumber = false
vim.o.wrap = false
vim.o.signcolumn = "no"
vim.o.cursorline = true
vim.o.cmdheight = 0
-- Use base16 theme
vim.o.termguicolors = false

vim.keymap.set({ "n", "x" }, "q", "<Cmd>qa!<CR>")

vim.api.nvim_create_autocmd("TextYankPost", {
  group = Fish.augroup,
  pattern = "*",
  callback = function()
    vim.hl.hl_op({ higroup = "Search", timeout = 100 })
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.o.scrollback = 100000
    vim.api.nvim_open_term(0, {})
    vim.cmd("normal! G<C-e>")
    vim.keymap.set("n", "q", "<cmd>qa!<cr>", { buffer = 0 })
    vim.o.cmdheight = 0
  end,
})
