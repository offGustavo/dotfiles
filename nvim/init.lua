-- vim: foldmethod=marker

-- WARN: Before this, some settings are set by sysinit.vim
-- file:/etc/xdg/nvim/sysinit.vim

vim.o.modeline = true
-- vim.o.modelineexpr = true -- allow foldexpr/foldtext in modelines
vim.o.exrc = false

-- Global Things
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

-- {{{ Config
-- WARN: When the SCROLL_MODE env var is set the config stop here
if os.getenv("SCROLL_MODE") then
  require("config.kitty")
  require("kitty-remote")
  return
end

require "config.options"
require "config.options.ui2"
require "config.options.fold"
require "config.options.lsp"
require "config.autocmds"
require "config.commands"
vim.schedule(function()
  require "config.keymaps"
  require "config.keymaps.multicursor"
  require "config.keymaps.emacs"
  require "config.keymaps.clipboard"
end)
-- require "Fish.easymode"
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
vim.schedule(function()
  require "offGustavo.espeto"
  require "offGustavo.TabTerm"
  require "compile".setup({ commands = true, quickfix = true })
  -- require "offGustavo.sneak".setup()
  -- require "offGustavo.Lazygit"
  -- require "offGustavo.Yazi"
end)
require "offGustavo.dashboard".setup()
vim.api.nvim_create_autocmd("BufEnter", {
  callback = function()
    require "offGustavo.ui.comment-todo"
    require "offGustavo.ui.highlight_operation"
  end,
})

require("kitty-remote").setup()
-- vim.cmd.colorscheme("nord-vim")

-- }}}

-- {{{ Vim Pack
vim.pack.add({
  "https://github.com/nvim-mini/mini.nvim",

  "https://github.com/rafamadriz/friendly-snippets",
  { src = "https://github.com/Saghen/blink.cmp", version = vim.version.range("v1") },

  "https://github.com/tpope/vim-fugitive",

  "https://github.com/nvim-treesitter/nvim-treesitter",

  "https://github.com/xheisenbugx/org.nvim",

  "https://github.com/folke/tokyonight.nvim",

  "https://github.com/ibhagwan/fzf-lua",
}, {
  load = function() end,
})
require "dired".setup()
require "minibuf".setup()
require "pack.mini"
require "pack.vim-fugitive"
require "pack.nvim-treesitter"
require "pack.blink"
require "pack.org"
require "pack.tokyonight"
require "pack.fzf"
-- }}}

-- -- {{{ Lazy Plugins
-- require "config.lazy".add({
--
--   -- LazyVim
--   -- { "LazyVim/LazyVim", import = "lazyvim.plugins" },
--
--   -- -- NvChad
--   -- {
--   --   "NvChad/NvChad",
--   --   lazy = false,
--   --   branch = "v2.5",
--   --   import = "nvchad.plugins",
--   --   config = function()
--   --     vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
--   --     -- load theme
--   --     dofile(vim.g.base46_cache .. "defaults")
--   --     dofile(vim.g.base46_cache .. "statusline")
--   --     require "nvchad.options"
--   --     vim.opt.fillchars = {
--   --       fold = " ",
--   --     }
--   --     require "config.options"
--   --     require "nvchad.mappings"
--   --     require "nvchad.autocmds"
--   --     -- Re set some options here...
--   --   end,
--   -- },
--   -- { import = "nvchad.blink.lazyspec" },
--
--   -- -- AstroNvim
--   -- {
--   --   "AstroNvim/AstroNvim",
--   --   -- version = "^6", -- Remove version tracking to elect for nightly AstroNvim
--   --   import = "astronvim.plugins",
--   --   opts = { -- AstroNvim options must be set here with the `import` key
--   --     mapleader = " ", -- This ensures the leader key must be configured before Lazy is set up
--   --     maplocalleader = "\\", -- This ensures the localleader key must be configured before Lazy is set up
--   --     icons_enabled = true, -- Set to false to disable icons (if no Nerd Font is available)
--   --     pin_plugins = nil, -- Default will pin plugins when tracking `version` of AstroNvim, set to true/false to override
--   --     update_notifications = true, -- Enable/disable notification about running `:Lazy update` twice to update pinned plugins
--   --   },
--   -- },
--   -- { import = "astronvim.community" },
--
--   -- General
--   { import = "plugins.mini.init" },
--   -- { import = "plugins.snacks.init" },
--   { import = "plugins.minibuf" },
--
--   -- Theme
--   -- { import = "plugins.themes.omni" },
--   -- { import = "plugins.themes.tokyonight" },
--   -- { import = "plugins.themes.nord" },
--   -- { import = "plugins.themes.base16" },
--   -- { import = "plugins.themes.silentium" },
--   {
--     dir = "~/Projects/shibuya.nvim/",
--     lazy = false,
--     config = function()
--       require("functions.colorscheme").colorscheme({
--         dark = "themery",
--         light = "themery-day",
--       })
--     end,
--   },
--
--   -- File Explorer
--   -- { import = "plugins.editor.explorer.canola" },
--   -- { import = "plugins.editor.explorer.oil" },
--   -- { import = "plugins.editor.explorer.yazi" },
--   -- { import = "plugins.editor.explorer.vim-dirvish" },
--   { import = "plugins.editor.explorer.dired" },
--   -- { import = "plugins.mini.files" },
--
--   -- Picker
--   { import = "plugins.editor.picker.fzf-lua" },
--   -- { import = "plugins.editor.picker.fzf-vim" },
--   -- { import = "plugins.editor.picker.telescope" },
--   -- { import = "plugins.snacks.picker" },
--   -- { import = "plugins.editor.picker.minibuffer" },
--   -- { import = "plugins.editor.picker.refer" },
--
--   -- Git
--   -- { import = "plugins.editor.fugitive" },
--   { import = "plugins.editor.neogit" },
--   -- { import = "plugins.editor.magit" },
--   { import = "plugins.mini.git" },
--   { import = "plugins.mini.diff" },
--
--   -- Quickfix
--   -- { import = "plugins.editor.quicker" },
--   -- { import = "plugins.editor.quilt" },
--   -- { import = "plugins.util.compile-mode" },
--   -- { import = "plugins.util.cuik" },
--   -- { "https://github.com/tpope/vim-dispatch", lazy = false },
--
--   -- LSP
--   -- { import = "plugins.coding.nvim-lspconfig" },
--   -- { import = "plugins.coding.mason" },
--   -- { import = "plugins.coding.mason-lspconfig" },
--
--   -- Treesitter
--   { import = "plugins.coding.nvim-treesitter" },
--   -- { import = "plugins.coding.nvim-treesitter-textobjects" },
--
--   -- Format
--   -- { import = "plugins.coding.conform" },
--   { import = "plugins.mini.align" },
--
--   -- Completion
--   { import = "plugins.coding.blink" },
--   -- { import = "plugins.coding.lazydev" },
--
--   -- Movement
--   -- { import = "plugins.editor.flash" },
--   -- { import = "plugins.editor.sneak" },
--
--   -- Marks
--   -- { import = "plugins.editor.harpoon" },
--
--   -- System
--   -- { "https://github.com/tpope/vim-eunuch", lazy = true, event = "CmdLineEnter" },
--   -- { import = "plugins.util.kitty-scrollback" },
--   -- { import = "plugins.util.tatr" },
--
--   -- Typing
--   -- { import = "plugins.mini.surround" },
--   -- { import = "plugins.util.typr" },
--
--   -- Sessions
--   -- { import = "plugins.util.nvim-sessionizer" },
--   -- { import = "plugins.util.servery" },
--
--   -- Agenda
--   { import = "plugins.util.org-nvim" },
--   -- { import = "plugins.util.orgmode" },
--
--   -- Markdown
--   -- { import = "plugins.ui.markview" },
--   -- { import = "plugins.ui.helpview" },
--
--   -- { import = "plugins.util.md-agenda" },
--   -- Which key
--   { import = "plugins.ui.which-key" },
--   -- { import = "plugins.mini.clue" },
--
--   -- { import = "plugins.ui.nvim-colorizer" },
--   { import = "plugins.mini.hipatterns" },
--
--   -- Fold Text
--   -- { import = "plugins.ui.foldtext" },
--   -- { import = "plugins.ui.crease" },
--
--   -- UI
--   -- { import = "plugins.ui.menu" },
--   -- { import = "plugins.ui.todo-comments" },
--   -- { import = "plugins.ui.baleia" },
--   -- { import = "plugins.ui.nvchad-ui" },
--   -- { import = "plugins.ui.noice" },
--   -- { import = "plugins.ui.lualine" },
--   -- { import = "plugins.ui.tabby" },
--   -- { "https://github.com/nstefan002/screenkey.nvim" },
-- })
-- -- }}}
