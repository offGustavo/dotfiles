local setl = vim.opt_local
local map = require("config.functions.map")

map {
  { "<localleader>r", "<Cmd>!python %<Cr>", silent = true, desc = "Execute File with Python", buffer = true },
  { "<localleader>R", "<Cmd>term python %<Cr>", silent = true, desc = "Execute File with Python", buffer = true },
}

setl.shiftwidth = 4 -- Size of an indent
setl.tabstop = 4 -- Number of spaces tabs count for
setl.softtabstop = 4 -- Number of spaces tabs count for in insert mode
setl.expandtab = true -- Convert tabs to spaces
setl.autoindent = true -- Copy indent from current line
setl.list = true

-- setl.listchars = {
--   tab = '» ',                      -- Visual indicator for tabs
--   trail = '·',                     -- Visual indicator for trailing spaces
--   extends = '⟩',                   -- Character shown when line is too long
--   precedes = '⟨',
--   nbsp = '␣',                      -- Non-breaking space
-- }
