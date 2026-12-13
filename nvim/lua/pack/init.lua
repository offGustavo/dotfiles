--- {{{ `vim.pack` Plugins
-- blink.cmp 7.26ms  CmdlineEnter      
-- conform.nvim 0.67ms  BufReadPost    
-- friendly-snippets 0.23ms  blink.cmp 
-- mini.nvim 4.67ms  VeryLazy          
-- minibuf.lua 0.49ms  start           
-- nvim-treesitter 2.86ms  VeryLazy    
-- org.nvim 5.25ms  VeryLazy           
--
-- Loaded (1)                           
-- quicker.nvim  qf                    
vim.pack.add {
  "https://github.com/nvim-mini/mini.nvim",
    "https://github.com/xheisenbugx/org.nvim",
}

require("pack.mini")
vim.schedule(function()
require("pack.org")
end)
--- }}}
