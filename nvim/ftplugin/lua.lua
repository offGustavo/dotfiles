local setl = vim.opt_local
local map = require("functions.map")

map {
   -- 
false, desc = "Execute Line in Lua", buffer = true },
  { "<localleader><C-e>", ":'<,'>lua<Cr>", mode = "x", silent = false, desc = "Execute Selection in Lua", buffer = true },
}

setl.formatprg = "stylua -"
setl.foldmethod = "expr"
setl.foldexpr = "v:lua.vim.treesitter.foldexpr()"
setl.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

vim.lsp.enable("lua_ls")
