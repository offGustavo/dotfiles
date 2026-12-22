local group = vim.api.nvim_create_augroup("Fish.kittyscrolback", { clear = false })
local setl = vim.o

setl.modeline = false
setl.clipboard = "unnamed,unnamedplus"
setl.readonly = true
setl.laststatus = 0
setl.number = false
setl.relativenumber = false
setl.wrap = false
setl.signcolumn = "no"
setl.cursorline = true
setl.cmdheight = 0
-- Use base16 theme
setl.termguicolors = false

vim.keymap.set({ "n", "x" }, "q", "<Cmd>qa!<CR>")

vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  pattern = "*",
  callback = function()
    vim.hl.hl_op({ higroup = "Search", timeout = 100 })
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  group = group,
  callback = function()
    vim.o.scrollback = 100000
    vim.api.nvim_open_term(0, {})
    vim.cmd("normal! G<C-e>")
    vim.keymap.set("n", "q", "<cmd>qa!<cr>", { buffer = 0 })
    vim.keymap.set("n", "y", '"+y', { buffer = 0 })
    vim.o.cmdheight = 0
  end,
})
