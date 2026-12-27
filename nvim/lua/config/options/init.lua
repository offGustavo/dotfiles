local setg = require("functions.set").set_global
local setl = vim.opt_local
local set = vim.opt_global
local create_autocmd = vim.api.nvim_create_autocmd

-- {{{ Options
-- set.mouse = ""
setg {
  termguicolors = true,

  number = true,
  relativenumber = true,

  -- Show cursor line per screen line
  cursorlineopt = "screenline,number",
  cursorline = false,

  -- -- Keeps default block for normal/command, vertical bar for insert, and sets 20% underline for visual
  -- guicursor = "n-c:block,i-ci-ve:ver25,r-cr:hor20,o:hor50,v:hor20",

  breakindent = true,
  breakindentopt = "list:-1",
  linebreak = true,
  wrap = false,
  showbreak = "↪",

  undofile = true,
  swapfile = false,

  updatetime = 100,
  timeoutlen = 400,

  splitright = true,
  splitbelow = true,

  inccommand = "split",

  confirm = true,

  -- A TAB character looks like 4 spaces
  tabstop = 2,
  -- Pressing the TAB key will insert spaces instead of a TAB character
  expandtab = true,
  -- Number of spaces inserted instead of a TAB character
  softtabstop = 2,
  -- Number of spaces inserted when indenting
  shiftwidth = 2,

  list = false,
  listchars = {
    space = "·",
    tab = "› ",
  },

  -- Mini Max

  -- -,_ work like separate words
  iskeyword = "@,48-57,192-255",
  -- Disable some built-in completion messages
  -- shortmess = "ICFOSWaco",
  shortmess = "IF",

  -- Allow going past end of line in blockwise mode
  virtualedit = "block",
  keymodel = "startsel,stopsel",
  conceallevel = 0,
}

vim.cmd([[
aunmenu PopUp.How-to\ disable\ mouse
" aunmenu PopUp.-2-
amenu PopUp.Exit <Cmd>qa!<CR>
]])

-- vim.cmd[[
--   set showbreak=↪\
--   set listchars=tab:→\ ,eol:↲,nbsp:␣,trail:•,extends:⟩,precedes:⟨
-- ]]

--- }}}

--- Initial default and runtime state tracker for syntax highlighting mode.
--- Controls if Treesitter and LSP semantic highlighting are enabled.
---
--- @type boolean
---
--- @usage
--- ```lua
--- -- Enable Treesitter + LSP semantic tokens
--- Fish.highlight_state = true
---
--- -- Fallback to classic Vim syntax only
--- Fish.highlight_state = false
--- ```
Fish.highlight_state = false
require "config.syntax_highlight"

-- {{{ Windows
if vim.fn.has("win32") == 1 then
  vim.cmd([[
  set noshelltemp
  let &shell = 'powershell'
  let &shellcmdflag = '-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -Command '
  let &shellcmdflag .= '[Console]::InputEncoding=[Console]::OutputEncoding=[System.Text.UTF8Encoding]::new();'
  let &shellcmdflag .= '$PSDefaultParameterValues[''Out-File:Encoding'']=''utf8'';'
  let &shellpipe  = '> %s 2>&1'
  set shellquote= shellxquote=
  ]])
end
-- }}}

-- {{{ Tittle
set.title = true
function Fish.cwd_title()
  -- vim.fs.normalize() converts the path, then ~ contract for readability
  local cwd = vim.fn.fnamemodify(vim.fn.getcwd(), ":~")
  -- cwd = vim.fs.basename(cwd)
  if vim.g.neovide then
    return "neovide <" .. cwd .. ">"
  end
  return "nvim <" .. cwd .. ">"
end
set.titlestring = "%{v:lua.Fish.cwd_title()}"
-- }}}

--- {{{ Autocomplete
-- [neovim native, built-in, lsp autocomplete · tomas vik](https://blog.viktomas.com/graph/neovim-native-built-in-lsp-autocomplete/)
-- prevent the built-in vim.lsp.completion autotrigger from selecting the first item
set.autocomplete = false
set.completeopt = { "menuone", "popup" }
set.complete = "o,.,b,spell"
set.wildmode = { "lastused", "full" }
set.wildoptions = "pum"
--- }}}

-- {{{ grepprg
-- better grep and find with ripgrep
Fish.grep_cmd = { "rg", "--vimgrep", "-uu", "--color=never" }

vim.api.nvim_create_user_command("Rg", function(fargs)
  local args, cmd = Fish.grep_cmd, ""
  table.insert(args, fargs.args)
  cmd = table.concat(args, " ")
  local result = vim.fn.systemlist(cmd)
  vim.fn.setqflist({}, "r", {
    title = "Results: " .. cmd,
    lines = result,
  })
  vim.cmd("copen")
end, { nargs = 1 })
---}}}

-- {{{ findfunc
set.findfunc = "v:lua.require'functions.find_files'.find_files"
-- }}}

-- {{{ Spell
vim.schedule(function()
  set.spelllang = "pt_br,en_us,es"
  set.spell = false
  set.spelloptions = "camel" -- Treat camelCase word parts as separate words

  vim.api.nvim_create_autocmd("FileType", {
    pattern = { "*.md", "*.org", "*.txt" },
    callback = function()
      setl.spell = true
    end,
  })
end)

--   local spell_on_choice = vim.schedule_wrap(function(_, idx)
--     if type(idx) == "number" then
--       vim.cmd("normal! " .. idx .. "z=")
--     end
--   end)
--   local spellsuggest_select = function()
--     if vim.v.count > 0 then
--       spell_on_choice(nil, vim.v.count)
--       return
--     end
--     local cword = vim.fn.expand("<cword>")
--     local prompt = "Change " .. vim.inspect(cword) .. " to:"
--     vim.ui.select(vim.fn.spellsuggest(cword, vim.o.lines), { prompt = prompt }, spell_on_choice)
--   end
--   vim.keymap.set("n", "Z+", spellsuggest_select, { desc = "Custom spelling suggestions" })
-- end)
-- }}}

-- {{{ statuscolumn
set.foldcolumn = "1"
set.signcolumn = "yes:1"
-- Status column settings
set.fillchars = {
  fold = " ",
  foldopen = "",
  foldclose = "",
  foldsep = " ",
  foldinner = " ",
}

set.statuscolumn = "%s%l %C "
-- setg.statuscolumn = "%!v:lua.require('functions.statuscolumn').build()"
-- vim.cmd [[
-- 		" Line number with bar separator and click handlers:
-- 		"set statuscolumn=%@SignCb@%s%=%T%@NumCb@%l│%T
--
-- 		" Line numbers in hexadecimal for non wrapped part of lines:
-- 		"let &stc='%=%{v:virtnum>0?"":printf("%x",v:lnum)} '
--
-- 		" Human readable line numbers with thousands separator:
-- 		"let &stc='%{substitute(v:lnum,"\\d\\zs\\ze\\' . '%(\\d\\d\\d\\)\\+$",",","g")}'
--
-- 		" Both relative and absolute line numbers with different
-- 		" highlighting for odd and even relative numbers:
-- 		"let &stc='%#NonText#%{&nu?v:lnum:""}'.'%=%{&rnu&&(v:lnum%2)?"\ ".v:relnum:""}' . '%#LineNr#%{&rnu&&!(v:lnum%2)?"\ ".v:relnum:""}'
-- ]]
-- }}}

-- {{{ statusline
-- set.laststatus = 3
set.showmode = true

-- set.fillchars:append({
--   stl = "-",
--   stlnc = "-"
-- })

-- Vim Like
set.fillchars:append({
  vert = "|",
  horiz = "−",
  horizup = "+",
  horizdown = "+",
})

-- set.fillchars:append({
--   vert = " ",
--   horiz = " ",
--   horizup = " ",
--   horizdown = " ",
-- })

-- From mini.statusline
-- Set statusline globally and dynamically decide which content to use
-- setg.statusline = [[ %{%(nvim_get_current_win()==#g:actual_curwin || &laststatus==3) ? v:lua.require('functions.statusline').build_statusline() : v:lua.require('functions.statusline').build_statusline_inactive()%} ]]
-- }}}

-- {{{ tabline
-- set.showtabline = 0
set.tabline = "%!v:lua.require('functions.tabline').build_tabline()"
-- }}}

-- {{{ quickfix
-- TODO: add custom quickfix list
-- vim.o.quickfixtextfunc = "v:lua.require('Fish.quickfix').format()"
--- }}}
