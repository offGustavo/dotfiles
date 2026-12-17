-- vim: foldmethod=marker
local map = require("functions.map")

-- {{{ Nvim

-- -- basic keymaps for nvim (if lazy fails for some reason)
-- vim.cmd([[
-- nmap <m-.> :fin<space>
-- nmap <m-/> :grep<space>
-- nmap <m-,> :b<space>
-- nmap <m-e> :ex<cr>
-- nmap <leader>vc :e $MYVIMRC<cr>
-- ]])

-- vim.keymap.del("n", "gd")
-- vim.keymap.del("n", "K")

-- vim.cmd([[
-- nmap <nowait> gd gd
-- nmap <nowait> gr gr
-- nmap <nowait> gD gD
-- nmap <nowait> K K
-- ]])

-- Comment Line/Selection
vim.keymap.set("n", { "<c-/>", "<c-_>" }, "gcc", { remap = true })
vim.keymap.set("i", { "<c-/>", "<c-_>" }, "<c-o>gcc", { remap = true })
vim.keymap.set("x", { "<c-/>", "<c-_>" }, ":norm gcc<Cr>", { remap = true })

-- Marks
vim.keymap.set("n", "dm", "<Cmd>exe 'delmarks ' . getcharstr()<Enter>", { desc = "Del mark <char>" })

-- Edit
vim.keymap.set("n", { "-", "<M-e>" }, ":e %:h<Cr>")
vim.keymap.set("n", "<leader>fd", ":e.<Cr>")

-- Edit init.lua/init.vim/vimrc
vim.keymap.set("n", "<leader>fC", ":e $MYVIMRC<Cr>", {
  silent = false,
  desc = "Edit the init config file",
})

-- Find
vim.keymap.set("n", "<leader>.", function()
  local buf_path = vim.api.nvim_buf_get_name(0)
  local dir = vim.fn.fnamemodify(buf_path, ":p:h")
  if dir == "" then
    dir = "."
  end
  local cmd = ":e " .. vim.fn.fnameescape(dir) .. "/"
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(cmd, true, false, true), "n", true)
end, { desc = "Find File Like Emacs" })
vim.keymap.set("n", { "<leader><space>", "<M-o>" }, ":fin<Space>", { desc = "Find File" })
vim.keymap.set("n", { "<leader>fo", "<leader>fr" }, ":browse oldfiles<Cr>", { desc = "Old Files" })
vim.keymap.set("n", "<leader>fc", ":e <C-r>=stdpath('config')<Cr>/", { desc = "Config Files" })
-- vim.keymap.set("n", { "<leader>/", "<M-s>" }, ":LiveGrep<Space>", { desc = "Find File" }) -- TODO: Better live grep...
vim.keymap.set("n", "<C-h>h", ":help<Space>", { desc = "Help" })
vim.keymap.set("n", { "<leader>,", "<M-b>" }, ":b<Space>", { desc = "Find File" })
vim.keymap.set("n", "<M-x>", ":lua<Space>", { desc = "Lua" })
vim.keymap.set("n", "<leader>uC", ":colorscheme<Space>", { desc = "Colors" })


-- vim.keymap.set("n", "<leader>.", function()
--   local buf_path = vim.api.nvim_buf_get_name(0)
--   local dir = vim.fn.fnamemodify(buf_path, ":p:h")
--   if dir == "" then
--     dir = "."
--   end
--   local cmd = ":e " .. vim.fn.fnameescape(dir) .. "/"
--   vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(cmd, true, false, true), "n", true)
-- end, {
--   desc = "Find file",
-- })

-- HACK: Delete last `/`, `/path/to/folder/` => /path/to/
vim.keymap.set("c", { "<M-Bs>", "<C-Bs>" }, function()
  local line, pos = vim.fn.getcmdline(), vim.fn.getcmdpos()
  local before, after = line:sub(1, pos - 1), line:sub(pos)
  -- Hide escaped spaces ("\ ") so they stay part of the name (same byte length)
  local start = before:gsub("\\ ", "__"):find("[^/%s]*/?%s*$")
  -- :help setcmdline() takes the new line and a 1-based byte position
  vim.fn.setcmdline(before:sub(1, start - 1) .. after, start)
end, {
  desc = "Delete path component backward",
})

-- Clean Highlight
vim.keymap.set("n", "<Esc>", vim.cmd.nohl, { desc = "Clear search highlight" })

-- NOTE: Use `.` to repeat last action
-- { "<", "<gv", silent = true, mode = "x", desc = "Better Indent" },
-- { ">", ">gv", silent = true, mode = "x", desc = "Better Indent" },

-- --- Better Go to file
-- { "gf", ":e <cfile><Cr>", silent = true, desc = "Better gf" },

-- -- Better gX(go to file externally)
-- {
--   "gX",
--   function()
--     local file = vim.fn.expand("%:p")
--     if file ~= "" then
--       vim.ui.open(file)
--     else
--       vim.notify("no file to open", vim.log.levels.WARN)
--     end
--   end,
--   silent = true,
--   desc = "Open current file",
-- },

-- {{{ Better walking between wrap lines
-- Use <Down> and <Up> to get the default behavior
-- vim.keymap.set("n", "j", "gj", { silent = true })
-- vim.keymap.set("n", "k", "gk", { silent = true })
--- }}}

--- Scroll
vim.keymap.set({ "n", "x" }, "<S-ScrollWheelUp>", "zh")
vim.keymap.set({ "n", "x" }, "<S-ScrollWheelDown>", "zl")
vim.keymap.set("i", "<S-ScrollWheelUp>", "<C-o>zh")
vim.keymap.set("i", "<S-ScrollWheelDown>", "<C-o>zl")

-- Normal mode in command line
-- vim.keymap.set("n", "<leader>;", ":<c-f>", { silent = true, desc = "Vi Command Mode" })

-- Restart neovim without a sesions
vim.keymap.set("n", "Zr", function()
  vim.cmd("restart!")
end, {
  desc = "Restart Without Session",
  silent = true,
})

-- New File
vim.keymap.set("n", "<leader>fn", ":enew<Cr>", {
  silent = true,
  desc = "New File",
})

-- Undotree
vim.keymap.set("n", "<leader>U", function()
  packadd "nvim.undotree"
  require("undotree").open()
end, {
  silent = true,
  desc = "Undo Tree",
})

--- }}}


vim.keymap.set("n", "<C-j>", vim.cmd.cnext)
vim.keymap.set("n", "<C-k>", vim.cmd.cprevious)
vim.keymap.set("n", "<M-j>", vim.cmd.lnext)
vim.keymap.set("n", "<M-k>", vim.cmd.lprevious)

map {
  -- {{{ Buffer
  { "<leader>ba", ":b #<Cr>", desc = "Alternative Buffer" },
  { "<leader>bd", ":bd<Cr>", desc = "Delete Buffer" },
  { "<leader>bD", ":bufdo bd<Cr>", desc = "Delete All Buffers" },
  -- }}}

  -- {{{ Substitute
  -- ThePrimeagen Keymaps
  -- stylua: ignore start
  { "<leader>rr",       ":s/",                                           silent = false,             mode = { "x", "n" },                    desc = "Substitute" },
  { "<leader>rR",       [[:s//gI<Left><Left><Left>]],                    silent = false,             mode = { "x", "n" },                    desc = "Substitute globally" },
  { "<leader>rg",       ":%s/",                                          silent = false,             mode = { "x", "n" },                    desc = "Substitute in entire file " },
  { "<leader>rG",       ":%s//gI<Left><Left><Left>",                     silent = false,             mode = { "x", "n" },                    desc = "Substitute in entire file globally", },
  { "<leader>rw",       [[:s/\<<C-r><C-w>\>//gI<Left><Left><Left>]],     silent = false,             mode = { "x", "n" },                    desc = "Substitute <cword>", },
  { "<leader>rW",       [[:%s/\<<C-r><C-w>\>//gI<Left><Left><Left>]],    silent = false,             mode = { "x", "n" },                    desc = "Substitute <cword> globally", },

  -- TODO: tow we have 's' back, so maybe we dont need this more?
  { "<leader>r<space>", [[S<esc>]],                                      silent = false,             desc = "Replace line with a blank line" },
  { "<leader>r<space>", [[:normal S<Esc>]],                              silent = true,              mode = "x",                             desc = "Replace selected lines with a blank line", },

  { "<leader>rn",       ":g//norm!<Left><Left><Left><Left><Left><Left>", mode = { "x", "n" },        desc = "g:/<searc>/norm!" },
  -- stylua: ignore end
  --- }}}

  -- {{{ Copy/Move
  {
    { "<C-,>", "<M-d>" },
    ":t.<cr>",
    silent = true,
    desc = "Duplicate line",
  },
  {
    "<M-S-N>",
    ":m +1<CR>==",
    silent = true,
    desc = "Move line down",
  },
  {
    "<M-S-P>",
    ":m -2<CR>==",
    silent = true,
    desc = "Move line up",
  },
  {
    "<M-S-N>",
    ":m '>+1<CR>gv=gv",
    mode = "x",
    silent = true,
    desc = "Move down",
  },
  {
    "<M-S-P>",
    ":m '<-2<CR>gv=gv",
    mode = "x",
    silent = true,
    desc = "Move up",
  },
  -- }}}

  -- {{{ Terminal
  {
    {
      "<M-;>",
      "<M-m><Esc>",
      "<Esc><Esc>",
    },
    "<C-\\><C-n>",
    silent = true,
    mode = { "t" },
    desc = "Go To Normal Mode in Terminal",
    nowait = true,
  },
  { "<M-m>n", ":term ", desc = "New Terminal" },
  { "<M-m>h", ":hor term ", desc = "New Horizontal Terminal" },
  { "<M-m>v", ":vert term ", desc = "New Vertical Terminal" },
  --- }}}

  -- {{{ Tabs

  {
    "<leader><Tab><Tab>",
    function()
      local count = vim.v.count
      if count > 0 then
        vim.cmd("norm " .. count .. "gt")
        return
      end
      vim.cmd.tabnew()
    end,
    desc = "New Tab",
  },

  -- {{{ Tabs
  { "<leader><Tab>c", "<cmd>tabclose<cr>", desc = "Close Tab" },
  { "<leader><Tab>o", "<cmd>tabonly<cr>", desc = "Close Other Tabs" },

  { "]<S-Tab>", "<cmd>tablast<cr>", desc = "Last Tab" },
  { "[<S-Tab>", "<cmd>tabfirst<cr>", desc = "First Tab" },

  { "]<Tab>", "<cmd>tabnext<cr>", desc = "Next Tab" },
  { "[<Tab>", "<cmd>tabprevious<cr>", desc = "Previous Tab" },

  { "<C-S-PageUp>", "<cmd>tabmove -1<cr>" },
  { "<C-S-PageDown>", "<cmd>tabmove +1<cr>" },

  { "<C-PageUp>", "<Cmd>tabnext<Cr>", mode = "t" },
  { "<C-PageDown>", "<Cmd>tabprev<Cr>", mode = "t" },
  -- }}}

  ---}}}
}

-- {{{ Fold
-- vim.keymap.set("n", "<leader>im", "O-- {{{<Esc>", { desc = "Insert fold open marker" })
-- vim.keymap.set("n", "<leader>iM", "o-- }}}<Esc>", { desc = "Insert fold close marker" })
-- vim.keymap.set("x", "<leader>im", function()
--   vim.cmd("'<normal O-- {{{")
--   vim.cmd("'>normal o-- }}}")
-- end, { desc = "Insert fold markers around selection" })
local function fold_marker()
  local open, close = unpack(vim.split(vim.wo.foldmarker, ",", { plain = true }))
  local prefix = "--- "

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local fold_end = vim.fn.foldclosedend(row)
  if fold_end ~= -1 then
    row = fold_end
  end -- don't insert inside a closed fold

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

  local current = vim.fn.getline(row)
  local indent = vim.fn.getline(open_row or row):match("^%s*")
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

vim.keymap.set("n", "<M-i>f", fold_marker, { desc = "Open/close fold marker" })

-- }}}

map {
  -- {{{ Zoom
  {
    {
      "<c-w>m",
      "<c-w><c-m>",
    },
    function()
      require("functions.zoom").zoom()
    end,
    desc = "Toggle pane/window zoom",
  },
  -- }}}

  -- {{{ LocList
  { "<leader>ll", ":lwindow<Cr>", desc = "Location List", silent = true },
  { "<leader>lp", ":lprev<Cr>", desc = "Location List", silent = true },
  { "<leader>ln", ":lnext<Cr>", desc = "Location List", silent = true },
  {
    "<leader>la",
    function()
      local pos = vim.api.nvim_win_get_cursor(0)
      local item = {
        bufnr = vim.api.nvim_get_current_buf(),
        lnum = pos[1],
        col = pos[2] + 1,
        text = vim.fn.getline("."),
      }
      vim.fn.setloclist(0, { item }, "a") -- "a" = append
      vim.notify("Adicionado à Location List")
    end,
    desc = "Adicionar item à Location List",
  },
  {
    "<leader>lr",
    function()
      vim.fn.setloclist(0, {}, "r") -- "r" = replace (aqui com vazio)
      vim.notify("Location List resetada")
    end,
    desc = "Resetar Location List",
  },
  --- }}}

  -- {{{ Quickfix
  { "n", "<leader>qo", "<Cmd>copen<Cr>", silent = true, desc = "Open Quickfix List" },
  { "n", "<leader>qc", "<Cmd>cclose<Cr>", silent = true, desc = "Close Quickfix List" },
  { "n", "<leader>qh", "<Cmd>chistory<Cr>", silent = true, desc = "List Quick Fix History" },
  { "n", "<leader>qn", "<Cmd>cnewer<Cr>", silent = true, desc = "Next Quickfix List" },
  { "n", "<leader>qp", "<Cmd>colder<Cr>", silent = true, desc = "Previous Quickfix List" },
  -- {
  --   "n",
  --   "<leader>q{i}",
  --   "<Cmd>chistory {i}<Cr>",
  --   range = { 1, 9 },
  --   silent = true,
  --   desc = "Go to {i} Quickfix",
  -- },
  -- }}}

  -- {{{ Make
  { "n", "<leader>cm", ":make ", desc = "Make", remap = true },
  { "n", "<leader>cM", "<Cmd>make<CR>", desc = "Run Make" },
  -- }}}

  -- {{{ Toggle
  -- Smart increase/decrease
  {
    {
      "<leader>ta",
      "<C-a>",
    },
    function()
      require("functions.toggle").increase()
    end,
    desc = "Inrease numbers and words",
  },
  {
    {
      "<leader>td",
      "<C-x>",
      "<M-a>",
    },
    function()
      require("functions.toggle").decrease()
    end,
    desc = "Decrease numbers and words",
  },

  {
    "<leader>tt",
    function()
      require("functions.toggle").toggle()
    end,
    desc = "Toggle Value",
  },

  {
    "<leader>uc",
    function()
      if vim.opt.conceallevel:get() == 3 then
        vim.o.conceallevel = 0
        return
      end
      vim.o.conceallevel = 3
    end,
    desc = "set conceallevel!",
  },

  {
    "<leader>ul",
    function()
      vim.o.cursorline = not vim.opt.cursorline:get()
    end,
    desc = "set cursorline!",
  },

  {
    "<leader>un",
    function()
      vim.o.number = not vim.opt.number:get()
    end,
    desc = "set number!",
  },

  {
    "<leader>ur",
    function()
      vim.o.relativenumber = not vim.opt.relativenumber:get()
    end,
    desc = "set relativenumber!",
  },

  {

    "<leader>uw",
    function()
      vim.o.wrap = not vim.opt.wrap:get()
    end,
    desc = "set wrap!",
  },

  {

    "<leader>us",
    function()
      vim.o.spell = not vim.opt.spell:get()
    end,
    desc = "set spell!",
  },

  {

    "<leader>ub",
    function()
      if vim.opt.background:get() == "light" then
        vim.o.background = "dark"
        return
      end
      vim.o.background = "light"
    end,
    desc = "set bg!",
  },

  {

    "<leader>ud",
    function()
      if vim.diagnostic.is_enabled() then
        vim.diagnostic.enable(false)
        return
      end
      vim.diagnostic.enable(true)
    end,
    desc = "set vim.diagnostic.enable()!",
  },

  {

    "<leader>ut",
    function()
      local buf = vim.api.nvim_get_current_buf()
      if vim.treesitter.highlighter.active[buf] then
        vim.treesitter.stop(buf)
        vim.cmd("syntax on")
      else
        if pcall(vim.treesitter.start, buf) then
          vim.cmd("syntax off")
        end
      end
    end,
    desc = "Toggle Treesitter highlight",
  },

  {

    "<leader>uT",
    function()
      local buf = vim.api.nvim_get_current_buf()
      local enabled = vim.lsp.semantic_tokens.is_enabled({ bufnr = buf })
      vim.lsp.semantic_tokens.enable(not enabled, { bufnr = buf })
    end,
    desc = "Toggle LSP semantic tokens",
  },

  {

    "<leader>u<C-t>",
    function()
      require("config.syntax_highlight").toggle_highlight(nil, true)
    end,
    desc = "Toggle LSP and Treesitter highlight",
  },
  {

    "<leader>uf",
    function()
      local fmd = { "expr", "indent", "marker" }
      local length = #fmd
      local current = vim.opt.foldmethod:get()
      local new
      local vim_count = vim.v.count

      if vim_count > 0 then
        new = fmd[vim_count]
        vim.o.foldmethod = new
        vim.notify("Current: " .. new, vim.log.levels.INFO)
        return
      end

      for i = 1, length do
        if fmd[i] == current then
          -- wrap around if index goes out of range
          if i == length then
            new = fmd[1]
          else
            new = fmd[i + 1]
          end
        end
      end

      vim.o.foldmethod = new
      vim.notify("Current: " .. new, vim.log.levels.INFO)
    end,
    desc = "set foldmethod!",
  },

  {
    "<leader>ui",
    function()
      vim.o.list = not vim.opt.list:get()
    end,
    desc = "set list!",
  },

  {
    "<leader>uS",
    function()
      vim.o.laststatus = vim.opt.laststatus:get() == 3 and 2 or 3
    end,
    desc = "set laststatus!",
  },
  -- }}}

  -- {{{ Log
  {
    "<leader>Lf",
    function()
      vim.notify("current foldmethod: " .. vim.opt.foldmethod:get(), vim.log.levels.INFO)
    end,
    desc = "Log current foldmethod",
  },
  --- }}}

  --- {{{ Cd
  -- :<t,b, >cd shortcut
  -- :b
  { "<leader>zf", ":cd %:h<Cr>", silent = false, desc = "Cd To File CWD" },
  { "<leader>zc", ":cd ", silent = false, desc = ":cd" },
  { "<leader>zb", ":bcd ", silent = false, desc = ":bcd" },
  { "<leader>zt", ":tcd ", silent = false, desc = ":tcd" },

  -- {{{ Zoxide
  -- Keybinds using vim.ui.select
  {
    "<leader>zz",
    function()
      require("functions.zoxide").zoxide_select("Zoxide:", "cd", true)
    end,
    desc = "Zoxide",
  },

  {
    "<leader>z<Tab>",
    function()
      require("functions.zoxide").zoxide_select("Zoxide Tab:", "tcd", true)
    end,
    desc = "Zoxide Tab",
  },
  {
    "<leader>z<Space>",
    function()
      require("functions.zoxide").zoxide_select("Zoxide Buffer:", "bcd", true)
    end,
    desc = "Zoxide Buffer",
  },

  -- }}}

  -- }}}
}

local fmt = string.format
local GIT_CMD = vim.fn.exists(":Git") == 1 and "Git" or "!git"
map {
  -- {{{ Git
  {
    "<leader>gP",
    function()
      vim.cmd(fmt("%s pull", GIT_CMD))
    end,
    desc = "Pull Changes",
  },
  {
    "<leader>gp",
    function()
      vim.cmd(fmt("%s push", GIT_CMD))
    end,
    desc = "Push Changes",
  },
  {
    "<leader>ga",
    function()
      vim.cmd(fmt("%s add %s", GIT_CMD, vim.fn.expand("%")))
    end,
    desc = "Git add current file",
  },
  {
    "<leader>gA",
    function()
      vim.cmd(fmt("%s add %s", GIT_CMD, vim.uv.cwd()))
    end,
    desc = "Git add current directory",
  },
  -- }}}
}

local VAULT = vim.fn.expand("~/Notes")
local EXT = ".org" -- ".md"

map {
  -- {{{ Obsidian
  {
    "<leader>nd",
    function()
      local notes_dir = VAULT .. "/DailyNotes"
      if vim.fn.isdirectory(notes_dir) == 0 then
        vim.notify("Notes directory does not exist: " .. notes_dir, vim.log.levels.ERROR)
        return
      end

      local current_date = os.date("%Y-%m-%d")
      local daily_note_path = notes_dir .. "/" .. current_date .. EXT

      vim.cmd.edit(vim.fn.fnameescape(daily_note_path))
    end,
    desc = "Today's Daily Note",
  },
  {
    "<leader>ng",
    function()
      local current_date_and_time = os.date("%Y-%m-%d %H:%M:%S")
      local commit_date = "vault backup: " .. current_date_and_time
      vim.cmd(fmt("%s -C %s add --all", GIT_CMD, VAULT))
      vim.cmd(fmt("%s -C %s commit -m '%s'", VAULT, GIT_CMD, commit_date))
      print("Commit: " .. commit_date)
    end,
    desc = "Commit All Changes From Vault",
  },
  {
    "<leader>nP",
    function()
      vim.cmd(fmt("%s -C %s pull", GIT_CMD, VAULT))
    end,
    desc = "Pull Changes",
  },
  {
    "<leader>np",
    function()
      vim.cmd(fmt("%s -C %s push", GIT_CMD, VAULT))
    end,
    desc = "Push Changes",
  },
  --- }}}
}

-- FIXME: try to fix this
-- vim.keymap.set("c", "w!!", "w !sudo tee > /dev/null %", { silent = true, desc = "Write as Sudo" })
