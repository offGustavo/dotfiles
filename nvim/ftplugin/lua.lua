local setl = vim.opt_local
local map = require("config.functions.map")

map {
  { "<localleader>s", "<Cmd>source %<Cr>", silent = true, desc = "Source File", buffer = true },
  { "<localleader>R", ":luafile %<CR>", desc = "Execute File with Neovim", buffer = true },
  { "<localleader>r", "<Cmd>!%<Cr>", silent = true, desc = "Execute File External", buffer = true },
  -- vim.keymap.set("n", "<localleader>im", "I-- {{{<Esc>o}}}<Esc>O<Esc>S", { silent = true, desc = "Execute File External", buffer = true })
  -- https://www.youtube.com/watch?v=UE6XQTAxwE0
  { "<localleader>l", ":.lua<Cr>", silent = true, desc = "Execute Line in Lua", buffer = true },
  { "<localleader>l", ":'<,'>lua<Cr>", mode = "x", silent = true, desc = "Execute Selection in Lua", buffer = true },
}

setl.formatprg = "stylua -"
setl.foldmethod = "expr"
setl.foldexpr = "v:lua.vim.treesitter.foldexpr()"
setl.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

vim.lsp.enable("lua_ls")
