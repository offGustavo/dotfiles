-- vim: foldmethod=marker
-- NOTE: this module is already required inside `vim.schedule` (see init.lua),
-- so the keymaps are set right away (`map(..., true)`) to keep their order
-- relative to config.keymaps.{multicursor,emacs,clipboard}.

local map = require("functions.map")
local fmt = string.format
local fn = vim.fn

local VAULT = fn.expand("~/Notes")
local NOTE_EXT = ".org" -- ".md"

-- {{{ Helpers

---Keymap rhs that toggles a boolean option.
---@param name string
---@return function
local function toggle_opt(name)
  return function()
    vim.o[name] = not vim.o[name]
  end
end

---Keymap rhs that cycles an option through `values`.
---An unknown current value moves to `values[1]`.
---@param name string
---@param values any[]
---@param opts? { count?: boolean, notify?: boolean } `count`: a count picks values[count]; `notify`: report the new value
---@return function
local function cycle_opt(name, values, opts)
  opts = opts or {}
  return function()
    local new = opts.count and values[vim.v.count] or nil
    if new == nil then
      local idx = 0
      for i, v in ipairs(values) do
        if v == vim.o[name] then
          idx = i
          break
        end
      end
      new = values[idx % #values + 1]
    end
    vim.o[name] = new
    if opts.notify then
      vim.notify(fmt("%s: %s", name, new), vim.log.levels.INFO)
    end
  end
end

---Run a git command, through fugitive when it's available.
---Resolved at call time, since fugitive may be lazy-loaded.
---@param args string
local function git(args)
  local cmd = fn.exists(":Git") == 2 and "Git" or "!git"
  vim.cmd(fmt("%s %s", cmd, args))
end


-- }}}

-- {{{ Functions

---Open `:e <dir of current buffer>/` on the command line, like Emacs' find-file.
local function find_file_here()
  local dir = fn.expand("%:p:h")
  if dir == "" then
    dir = "."
  end
  local keys = ":e " .. fn.fnameescape(dir) .. "/"
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "n", true)
end

---Delete one path component backward: `/path/to/folder/` -> `/path/to/`.
local function cmdline_delete_component()
  local line, pos = fn.getcmdline(), fn.getcmdpos()
  local before, after = line:sub(1, pos - 1), line:sub(pos)
  -- Hide escaped spaces ("\ ") so they stay part of the name (same byte length)
  local start = before:gsub("\\ ", "__"):find("[^/%s]*/?%s*$")
  -- :help setcmdline() takes the new line and a 1-based byte position
  fn.setcmdline(before:sub(1, start - 1) .. after, start)
end

---Insert a fold marker: closes the nearest open fold, or opens a new one.
local function fold_marker()
  local open, close = vim.wo.foldmarker:match("^(.-),(.*)$")
  local prefix = "--- "

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local fold_end = fn.foldclosedend(row)
  if fold_end ~= -1 then
    row = fold_end -- don't insert inside a closed fold
  end

  -- Find the folds that are still open anywhere in the buffer
  local stack = {}
  for lnum, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local s, e = line:find(open, 1, true)
    if s and not line:find("^%d", e + 1) then -- numbered markers need no closing
      table.insert(stack, lnum)
    elseif line:find(close, 1, true) then
      table.remove(stack)
    end
  end

  -- Nearest unclosed fold at or above the cursor
  local open_row
  for i = #stack, 1, -1 do
    if stack[i] <= row then
      open_row = stack[i]
      break
    end
  end

  local current = fn.getline(row)
  local indent = fn.getline(open_row or row):match("^%s*")
  local text = indent .. prefix .. (open_row and close or (open .. " "))

  -- Reuse the current line if it's blank, otherwise insert below
  local start = current:match("^%s*$") and row - 1 or row
  vim.api.nvim_buf_set_lines(0, start, row, false, { text })
  vim.api.nvim_win_set_cursor(0, { start + 1, 0 })
  vim.cmd("normal! zv")

  if not open_row then
    vim.cmd("startinsert!") -- insert mode at end of line
  end
end

---`<count><leader><Tab><Tab>` goes to tab {count}, otherwise opens a new tab.
local function tab_new_or_goto()
  if vim.v.count > 0 then
    vim.cmd.tabnext(vim.v.count)
  else
    vim.cmd.tabnew()
  end
end

local function loclist_add()
  local pos = vim.api.nvim_win_get_cursor(0)
  fn.setloclist(0, {
    {
      bufnr = vim.api.nvim_get_current_buf(),
      lnum = pos[1],
      col = pos[2] + 1,
      text = vim.api.nvim_get_current_line(),
    },
  }, "a")
  vim.notify("Adicionado à Location List")
end

local function loclist_reset()
  fn.setloclist(0, {}, "r")
  vim.notify("Location List resetada")
end

local function toggle_treesitter()
  local buf = vim.api.nvim_get_current_buf()
  if vim.treesitter.highlighter.active[buf] then
    vim.treesitter.stop(buf)
    vim.cmd("syntax on")
  elseif pcall(vim.treesitter.start, buf) then
    vim.cmd("syntax off")
  end
end

local function toggle_semantic_tokens()
  local filter = { bufnr = vim.api.nvim_get_current_buf() }
  vim.lsp.semantic_tokens.enable(not vim.lsp.semantic_tokens.is_enabled(filter), filter)
end

local function daily_note()
  local dir = VAULT .. "/DailyNotes"
  if fn.isdirectory(dir) == 0 then
    vim.notify("Notes directory does not exist: " .. dir, vim.log.levels.ERROR)
    return
  end
  vim.cmd.edit(fn.fnameescape(fmt("%s/%s%s", dir, os.date("%Y-%m-%d"), NOTE_EXT)))
end

local function vault_commit()
  local msg = "vault backup: " .. os.date("%Y-%m-%d %H:%M:%S")
  local vault = fn.shellescape(VAULT)
  git(fmt("-C %s add --all", vault))
  git(fmt("-C %s commit -m %s", vault, fn.shellescape(msg)))
  print("Commit: " .. msg)
end

local function zoxide(prompt, cd_cmd)
  return function()
    require("functions.zoxide").zoxide_select(prompt, cd_cmd, true)
  end
end

-- }}}

-- stylua: ignore start
map({
  -- {{{ General
  { "<C-[>", vim.cmd.nohl,                                                                          desc = "Clear search highlight" },
  { "dm", "<Cmd>exe 'delmarks ' . getcharstr()<Cr>",                                                desc = "Del mark <char>" },
  { "Zr", "<Cmd>restart!<Cr>",                                                      silent = true,  desc = "Restart Without Session" },
  { "<leader>fn", "<Cmd>enew<Cr>",                                                  silent = true,  desc = "New File" },
  { "<leader>fC", ":e $MYVIMRC<Cr>",                                                silent = false, desc = "Edit the init config file" },
  { "<leader>.", find_file_here,                                                                    desc = "Find File Like Emacs" },
  {  { "<M-BS>", "<C-BS>", "<C-w>" }, cmdline_delete_component, mode = "c",                         desc = "Delete path component backward" },
  { "<M-i>f", fold_marker,                                                                          desc = "Open/close fold marker" },
  { "<leader>U", function() require("undotree").open() end, load = "nvim.undotree", silent = true,  desc = "Undo Tree" },
  { { "<C-w>m", "<C-w><C-m>" }, function() require("functions.zoom").zoom() end,                    desc = "Toggle pane/window zoom" },
  -- }}}

  -- {{{ Comment
  { "<C-;>", "gcc",           mode = "n", remap = true, desc = "Comment line" },
  { "<C-;>", "<C-o>gcc",      mode = "i", remap = true, desc = "Comment line" },
  { "<C-;>", ":norm gcc<Cr>", mode = "x", remap = true, desc = "Comment lines" },
  -- }}}

  -- {{{ Scroll
  { "<S-ScrollWheelUp>",   "zh",      mode = { "n", "x" } },
  { "<S-ScrollWheelDown>", "zl",      mode = { "n", "x" } },
  { "<S-ScrollWheelUp>",   "<C-o>zh", mode = "i" },
  { "<S-ScrollWheelDown>", "<C-o>zl", mode = "i" },
  -- }}}

  -- {{{ Copy/Move
  { { "<M-d>", "ð" }, ":t.<Cr>",               silent = true, desc = "Duplicate line" },
  { "<C-S-j>", ":m +1<Cr>==",                  silent = true, desc = "Move line down" },
  { "<C-S-k>", ":m -2<Cr>==",                  silent = true, desc = "Move line up" },
  { "<C-S-j>", ":m '>+1<Cr>gv=gv", mode = "x", silent = true, desc = "Move down" },
  { "<C-S-k>", ":m '<-2<Cr>gv=gv", mode = "x", silent = true, desc = "Move up" },
  -- }}}

  -- {{{ Substitute (ThePrimeagen)
  { "<leader>rr", ":s/",                                          mode = { "n", "x" }, silent = false, desc = "Substitute" },
  { "<leader>rR", [[:s//gI<Left><Left><Left>]],                   mode = { "n", "x" }, silent = false, desc = "Substitute globally" },
  { "<leader>rg", ":%s/",                                         mode = { "n", "x" }, silent = false, desc = "Substitute in entire file" },
  { "<leader>rG", [[:%s//gI<Left><Left><Left>]],                  mode = { "n", "x" }, silent = false, desc = "Substitute in entire file globally" },
  { "<leader>rw", [[:s/\<<C-r><C-w>\>//gI<Left><Left><Left>]],    mode = { "n", "x" }, silent = false, desc = "Substitute <cword>" },
  { "<leader>rW", [[:%s/\<<C-r><C-w>\>//gI<Left><Left><Left>]],   mode = { "n", "x" }, silent = false, desc = "Substitute <cword> globally" },
  { "<leader>rn", ":g//norm!<Left><Left><Left><Left><Left><Left>",mode = { "n", "x" },                 desc = "g:/<search>/norm!" },
  { "<leader>r<Space>", "S<Esc>",          silent = false, desc = "Replace line with a blank line" },
  { "<leader>r<Space>", ":normal S<Esc>",  mode = "x", silent = true,  desc = "Replace selected lines with a blank line" },
  -- }}}

  -- {{{ Buffer
  { "<leader>ba", "<Cmd>b #<Cr>",     desc = "Alternative Buffer" },
  { "<leader>bd", "<Cmd>bd<Cr>",      desc = "Delete Buffer" },
  { "<leader>bD", "<Cmd>bufdo bd<Cr>", desc = "Delete All Buffers" },
  -- }}}

  -- {{{ Terminal
  { { "<M-;>", "<M-m><Esc>", "<Esc><Esc>" }, "<C-\\><C-n>", mode = "t", silent = true, nowait = true, desc = "Go To Normal Mode in Terminal" },
  { "<M-m>n", ":term ",      desc = "New Terminal" },
  { "<M-m>h", ":hor term ",  desc = "New Horizontal Terminal" },
  { "<M-m>v", ":vert term ", desc = "New Vertical Terminal" },
  -- }}}

  -- {{{ Tabs
  { "<leader><Tab><Tab>", tab_new_or_goto,        desc = "New Tab" },
  { "<leader><Tab>c",     "<Cmd>tabclose<Cr>",    desc = "Close Tab" },
  { "<leader><Tab>o",     "<Cmd>tabonly<Cr>",     desc = "Close Other Tabs" },
  { "]<Tab>",             "<Cmd>tabnext<Cr>",     desc = "Next Tab" },
  { "[<Tab>",             "<Cmd>tabprevious<Cr>", desc = "Previous Tab" },
  { "]<S-Tab>",           "<Cmd>tablast<Cr>",     desc = "Last Tab" },
  { "[<S-Tab>",           "<Cmd>tabfirst<Cr>",    desc = "First Tab" },
  { "<C-S-PageUp>",       "<Cmd>tabmove -1<Cr>",  desc = "Move Tab Left" },
  { "<C-S-PageDown>",     "<Cmd>tabmove +1<Cr>",  desc = "Move Tab Right" },
  { "t", "<C-PageUp>",    "<Cmd>tabprevious<Cr>", desc = "Previous Tab" },
  { "t", "<C-PageDown>",  "<Cmd>tabnext<Cr>",     desc = "Next Tab" },
  -- }}}

  -- {{{ Location list
  { "<leader>ll", "<Cmd>lwindow<Cr>", desc = "Location List" },
  { "<leader>lp", "<Cmd>lprev<Cr>",   desc = "Previous Location" },
  { "<leader>ln", "<Cmd>lnext<Cr>",   desc = "Next Location" },
  { "<leader>la", loclist_add,        desc = "Adicionar item à Location List" },
  { "<leader>lr", loclist_reset,      desc = "Resetar Location List" },
  -- }}}

  -- {{{ Quickfix
  { "<leader>qo", "<Cmd>copen<Cr>",    desc = "Open Quickfix List" },
  { "<leader>qc", "<Cmd>cclose<Cr>",   desc = "Close Quickfix List" },
  { "<leader>qh", "<Cmd>chistory<Cr>", desc = "List Quickfix History" },
  { "<leader>qn", "<Cmd>cnewer<Cr>",   desc = "Next Quickfix List" },
  { "<leader>qp", "<Cmd>colder<Cr>",   desc = "Previous Quickfix List" },
  -- }}}

  -- {{{ Make
  { "<leader>cm", ":make ",        desc = "Make" },
  { "<leader>cM", "<Cmd>make<Cr>", desc = "Run Make" },
  -- }}}

  -- {{{ Increase/decrease/toggle values
  { { "<leader>ta", "<C-a>" },          function() require("functions.toggle").increase() end, desc = "Increase numbers and words" },
  { { "<leader>td", "<C-x>", "<M-a>" }, function() require("functions.toggle").decrease() end, desc = "Decrease numbers and words" },
  { "<leader>tt",                       function() require("functions.toggle").toggle() end,   desc = "Toggle Value" },
  -- }}}

  -- {{{ UI toggles
  { "<leader>ub",     cycle_opt("background", { "light", "dark" }),            desc = "set bg!" },
  { "<leader>uc",     cycle_opt("conceallevel", { 3, 0 }),                     desc = "set conceallevel!" },
  { "<leader>uf",     cycle_opt("foldmethod", { "expr", "indent", "marker" }, { count = true, notify = true }), desc = "set foldmethod!" },
  { "<leader>uS",     cycle_opt("laststatus", { 3, 2 }),                       desc = "set laststatus!" },
  { "<leader>ui",     toggle_opt("list"),                                      desc = "set list!" },
  { "<leader>ul",     toggle_opt("cursorline"),                                desc = "set cursorline!" },
  { "<leader>un",     toggle_opt("number"),                                    desc = "set number!" },
  { "<leader>ur",     toggle_opt("relativenumber"),                            desc = "set relativenumber!" },
  { "<leader>us",     toggle_opt("spell"),                                     desc = "set spell!" },
  { "<leader>uw",     toggle_opt("wrap"),                                      desc = "set wrap!" },
  { "<leader>ud",     function() vim.diagnostic.enable(not vim.diagnostic.is_enabled()) end, desc = "set vim.diagnostic.enable()!" },
  { "<leader>ut",     toggle_treesitter,                                       desc = "Toggle Treesitter highlight" },
  { "<leader>uT",     toggle_semantic_tokens,                                  desc = "Toggle LSP semantic tokens" },
  { "<leader>u<C-t>", function() require("config.syntax_highlight").toggle_highlight(nil, true) end, desc = "Toggle LSP and Treesitter highlight" },
  { "<leader>Lf",     function() vim.notify("foldmethod: " .. vim.o.foldmethod) end, desc = "Log current foldmethod" },
  -- }}}

  -- {{{ Cd / Zoxide
  { "<leader>zf",       "<Cmd>cd %:h<Cr>", desc = "Cd To File CWD" },
  { "<leader>zc",       ":cd ",  silent = false, desc = ":cd" },
  { "<leader>zb",       ":bcd ", silent = false, desc = ":bcd" },
  { "<leader>zt",       ":tcd ", silent = false, desc = ":tcd" },
  { "<leader>zz",       zoxide("Zoxide:", "cd"),         desc = "Zoxide" },
  { "<leader>z<Tab>",   zoxide("Zoxide Tab:", "tcd"),    desc = "Zoxide Tab" },
  { "<leader>z<Space>", zoxide("Zoxide Buffer:", "bcd"), desc = "Zoxide Buffer" },
  -- }}}

  -- {{{ Git
  { "<leader>gP", function() git("pull") end,                                                desc = "Pull Changes" },
  { "<leader>gp", function() git("push") end,                                                desc = "Push Changes" },
  { "<leader>ga", function() git(fmt("add %s", fn.fnameescape(fn.expand("%")))) end, desc = "Git add current file" },
  { "<leader>gA", function() git("add --all") end,                                           desc = "Git add all" },
  -- }}}

  -- {{{ Notes
  { "<leader>nd",  daily_note,   desc = "Today's Daily Note" },
  { "<leader>ngc", vault_commit, desc = "Commit All Changes From Vault" },
  { "<leader>ngP", function() git(fmt("-C %s pull", fn.shellescape(VAULT))) end, desc = "Pull Vault Changes" },
  { "<leader>ngp", function() git(fmt("-C %s push", fn.shellescape(VAULT))) end, desc = "Push Vault Changes" },
  -- }}}
}, true)
-- stylua: ignore end
