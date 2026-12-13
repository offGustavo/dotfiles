--vim: foldmethod=marker

-- WARN: Before this, some settings are set by sysinit.vim
-- file:/etc/xdg/nvim/sysinit.vim

vim.o.modeline = true
vim.o.exrc = false

-- {{{ Global Things
-- PERF:
vim.loader.enable()

_G.Fish = {}
Fish.augroup = vim.api.nvim_create_augroup("Fish.config", { clear = false })

-- {{{ Map Leader and Local Leader
vim.cmd [[
" <space> as leader
let g:mapleader = " "
" <C-c> as local leader
let g:maplocalleader = "\<C-c>"
]]
-- }}}

-- }}}

-- {{{ Config
-- WARN: When the SCROLL_MODE env var is set the config stop here

require "config.options"
require "config.options.ui2"
require "config.options.fold"
require "config.options.lsp"
require "config.autocmds"
require "config.commands"
require "config.keymaps"
require "config.keymaps.multicursor"
require "config.keymaps.emacs"
require "config.clipboard"
require "config.windows"

if vim.g.neovide then
  require "config.neovide"
end

-- }}}

-- {{{ Local Plugins
-- TODO: Move this files to
-- [ ] Setup    -> config.options
-- [ ] Autocmds -> config.autocmds
-- [ ] Keymaps  -> config.keymaps
require "offGustavo.espeto"
require "offGustavo.Lazygit"
require "offGustavo.TabTerm"
require "offGustavo.Yazi"
require "offGustavo.ui.comment-todo"
require "offGustavo.ui.highlight_operation"
require "offGustavo.Compile"
vim.g.cuik = {
  short_cmds = true,
}

vim.g.loaded_netrw = true
vim.g.loaded_nvim_dir_plugin = true
require("dired").setup()
vim.keymap.set("n", "<M-e>", ":DiredJump<Cr>")
vim.keymap.set("n", "-", ":DiredJump<Cr>")
vim.keymap.set("n", "<leader>fd", ":Dired<Cr>")

require("minibuf").setup({
  style = "ivy",
  max_height = 5,
  ui_select = true,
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
vim.keymap.set("n", { "<leader>/", "<M-s>" }, ":LiveGrep<Space>", { desc = "Find File" }) -- TODO: Better live grep...
vim.keymap.set("n", "<C-h>h", ":help<Space>", { desc = "Help" })
vim.keymap.set("n", { "<leader>,", "<M-b>" }, ":b<Space>", { desc = "Find File" })
vim.keymap.set("n", "<M-x>", ":lua<Space>", { desc = "Lua" })

require("magit").setup()
require("kitty-remote").setup()

if os.getenv("SCROLL_MODE") then
  local source = require("functions.source")
  source "kitty"
  vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = function()
      vim.o.scrollback = 100000
      vim.api.nvim_open_term(0, {})
      vim.cmd("normal! G")

      vim.keymap.set("n", "q", "<cmd>qa!<cr>", { buffer = 0 })
    end,
  })
  return
end

-- }}}

-- {{{ Lazy Plugins
require "config.lazy".add({

  -- LazyVim
  -- { "LazyVim/LazyVim", import = "lazyvim.plugins" },

  -- -- NvChad
  -- {
  --   "NvChad/NvChad",
  --   lazy = false,
  --   branch = "v2.5",
  --   import = "nvchad.plugins",
  --   config = function()
  --     vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
  --     -- load theme
  --     dofile(vim.g.base46_cache .. "defaults")
  --     dofile(vim.g.base46_cache .. "statusline")
  --     require "nvchad.options"
  --     vim.opt.fillchars = {
  --       fold = " ",
  --     }
  --     require "config.options"
  --     require "nvchad.mappings"
  --     require "nvchad.autocmds"
  --     -- Re set some options here...
  --   end,
  -- },
  -- { import = "nvchad.blink.lazyspec" },

  -- -- AstroNvim
  -- {
  --   "AstroNvim/AstroNvim",
  --   -- version = "^6", -- Remove version tracking to elect for nightly AstroNvim
  --   import = "astronvim.plugins",
  --   opts = { -- AstroNvim options must be set here with the `import` key
  --     mapleader = " ", -- This ensures the leader key must be configured before Lazy is set up
  --     maplocalleader = "\\", -- This ensures the localleader key must be configured before Lazy is set up
  --     icons_enabled = true, -- Set to false to disable icons (if no Nerd Font is available)
  --     pin_plugins = nil, -- Default will pin plugins when tracking `version` of AstroNvim, set to true/false to override
  --     update_notifications = true, -- Enable/disable notification about running `:Lazy update` twice to update pinned plugins
  --   },
  -- },
  -- { import = "astronvim.community" },

  -- General
  { import = "plugins.general.mini" },
  -- { import = "plugins.general.snacks.util" },
  -- { import = "plugins.general.minibuf" },

  -- Theme
  -- { import = "plugins.themes.omni" },
  -- { import = "plugins.themes.tokyonight" },
  { import = "plugins.themes.nord" },
  -- { import = "plugins.themes.base16" },
  -- { import = "plugins.themes.silentium" },

  -- File Explorer
  -- { import = "plugins.editor.explorer.canola" },
  -- { import = "plugins.editor.explorer.oil" },
  -- { import = "plugins.editor.explorer.yazi" },
  -- { import = "plugins.editor.explorer.vim-dirvish" },
  -- { import = "plugins.editor.explorer.dired" },

  -- Picker
  { import = "plugins.editor.picker.fzf-lua" },
  -- { import = "plugins.editor.picker.fzf-vim" },
  -- { import = "plugins.editor.picker.telescope" },
  -- { import = "plugins.general.snacks.picker" },
  -- { import = "plugins.editor.picker.minibuffer" },
  -- { import = "plugins.editor.picker.refer" },

  -- Git
  -- { import = "plugins.editor.fugitive" },
  -- { import = "plugins.editor.neogit" },
  -- { import = "plugins.editor.magit" },

  -- Quickfix
  { import = "plugins.editor.quicker" },
  -- { import = "plugins.editor.quilt" },
  -- { import = "plugins.util.compile-mode" },
  -- { import = "plugins.util.cuik" },

  -- -- LSP
  -- { import = "plugins.coding.nvim-lspconfig" },
  -- { import = "plugins.coding.mason" },
  -- { import = "plugins.coding.mason-lspconfig" },

  -- Treesitter
  { import = "plugins.coding.nvim-treesitter" },
  -- { import = "plugins.coding.nvim-treesitter-textobjects" },

  -- Format
  { import = "plugins.coding.conform" },

  -- Completion
  -- { import = "plugins.coding.blink" },
  -- { import = "plugins.coding.lazydev" },

  -- Navigation
  -- { import = "plugins.editor.flash" },
  { import = "plugins.editor.sneak" },
  -- { import = "plugins.editor.harpoon" },

  -- System
  -- { "https://github.com/tpope/vim-eunuch", lazy = true, event = "CmdLineEnter" },
  -- { import = "plugins.util.kitty-scrollback" },
  -- { import = "plugins.util.tatr" },

  -- Typing
  -- { import = "plugins.util.typr" },

  -- Sessions
  -- { import = "plugins.util.nvim-sessionizer" },
  -- { import = "plugins.util.servery" },

  -- Agenda
  { import = "plugins.util.org-nvim" },
  -- { import = "plugins.util.orgmode" },

  -- Markdown
  -- { import = "plugins.ui.markview" },
  -- { import = "plugins.ui.helpview" },
  -- { import = "plugins.util.md-agenda" },

  -- UI
  -- { import = "plugins.ui.which-key" },
  -- { import = "plugins.ui.menu" },
  -- { import = "plugins.ui.nvim-colorizer" },
  -- { import = "plugins.ui.todo-comments" },
  -- { import = "plugins.ui.baleia" },
  -- { import = "plugins.ui.nvchad-ui" },
  -- { import = "plugins.ui.noice" },
  -- { import = "plugins.ui.lualine" },
  -- { import = "plugins.ui.tabby" },
  -- { import = "plugins.ui.foldtext" },
  -- { "https://github.com/nstefan002/screenkey.nvim" },
})
-- }}}

-- local autocmd = vim.api.nvim_create_autocmd
--
-- autocmd("VimEnter", {
--   command = ":silent !kitty @ set-spacing padding=0 margin=0",
-- })
--
-- autocmd("VimLeavePre", {
--   command = ":silent !kitty @ set-spacing padding=20 margin=10",
-- })
