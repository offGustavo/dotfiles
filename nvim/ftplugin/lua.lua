local setl = vim.opt_local
local map = require("functions.map")

map {
  { "<localleader><C-r>", ":luafile %<CR>", desc = "Execute File with Neovim", silent = false, buffer = true },
  -- { "<localleader><C-f>", "<Cmd>!%<Cr>", silent = false, desc = "Execute File External", buffer = true },
  -- https://www.youtube.com/watch?v=UE6XQTAxwE0
  -- NOTE: lisp-mode like keybinds
  { "<localleader><C-b>", "<Cmd>source %<Cr>", silent = false, desc = "Source File", buffer = true },
  -- { "<localleader><C-e>", ":.lua<Cr>", silent = false, desc = "Execute Line in Lua", buffer = true },
  {
    "<localleader><C-e>",
    ":'<,'>lua<Cr>",
    mode = "x",
    silent = false,
    desc = "Execute Selection in Lua",
    buffer = true,
  },
}

setl.foldmethod = "expr"
setl.foldexpr = "v:lua.vim.treesitter.foldexpr()"
setl.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

-- -- setl.formatprg = "stylua -"
require("format").attach({
  function(file)
    return { "stylua", "--search-parent-directories", "--respect-ignores", "--stdin-filepath", file, "-" }
  end,
})

vim.schedule(function()
  vim.lsp.enable("lua_ls")
end)
