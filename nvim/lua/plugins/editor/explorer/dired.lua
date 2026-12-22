-- if vim.fn.has("win32") == 1 then
--   vim.cmd [[
--   packadd netrw
--   nmap <M-e> :Ex<CR>
--   nmap - :Ex<CR>
--   nmap <leader>fd :.<CR>
--   ]]
--   return {}
--   -- }}}
-- end

return {
  -- dir = "~/Projects/dired.lua/",
  "https://github.com/offGustavo/dired.lua",
  dev = true,
  lazy = true,
  ft = "directory",
  cmd = { "Dired", "DiredJump" },
  -- enabled = vim.fn.has("win32") ~= 1,
  opts = {
    show_hidden = true, -- list dotfiles
    group_dirs = true, -- directories first
    sort = "name", -- "name" | "time"
    details = true, -- show permissions/owner/group/size/date
    hijack_netrw = true, -- open directories in Dired, not netrw / nvim.dir
    -- lhs -> action name, see |dired-keybinds|
    keys = {
      ["<CR>"] = "find_file",
      e = "find_file",
      f = "find_file",
      o = "find_file_other_window",
      ["-"] = "up_directory",
      gr = "revert", -- Emacs: g
      s = "sort",
      ["("] = "toggle_details",
      ["<"] = "prev_dirline",
      [">"] = "next_dirline",
      m = "mark",
      u = "unmark",
      ["<BS>"] = "unmark_backward",
      U = "unmark_all",
      ["*!"] = "unmark_all",
      t = "toggle_marks",
      ["*t"] = "toggle_marks",
      ["**"] = "mark_executables",
      ["*/"] = "mark_directories",
      ["*@"] = "mark_symlinks",
      ["%m"] = "mark_regex",
      ["*%"] = "mark_regex",
      d = "flag",
      ["%d"] = "flag_regex",
      ["~"] = "flag_backups",
      ["#"] = "flag_autosaves",
      x = "execute",
      D = "delete",
      R = "rename",
      C = "copy",
      S = "symlink",
      ["gH"] = "hardlink",
      H = false,
      ["%R"] = "rename_regex",
      ["%C"] = "copy_regex",
      ["+"] = "mkdir",
      ["="] = "chmod",
      M = false,
      O = "chown",
      T = "touch",
      ["!"] = "shell",
      X = "shell",
      ["&"] = "async_shell",
      ["_"] = "diff",
      W = "open_external",
      w = false,
      gy = "copy_filename", -- Emacs: w
      q = "quit",
      ["?"] = "help",
      i = "wdired",
      N = "create_file",
    },
    wdired_keys = {
      ["<C-c><C-c>"] = "commit",
      ["<C-x><C-s>"] = "commit",
      ["<C-c><C-k>"] = "abort",
      ["<C-c><Esc>"] = "abort",
      ["ZZ"] = "commit",
      ["ZQ"] = "abort",
    },
  },
  init = function()
    vim.g.loaded_netrw = true
    vim.g.loaded_nvim_dir_plugin = true
  end,
  keys = {
    { "<M-e>", ":DiredJump<Cr>" },
    { "-", ":DiredJump<Cr>" },
    { "<leader>fd", ":Dired<Cr>" },
  },
}

-- return {
--   "https://github.com/nvimdev/dired.nvim",
--   lazy = false,
-- }

-- return {
--   "https://github.com/X3eRo0/dired.nvim",
--   dependencies = { "MunifTanjim/nui.nvim" },
--   lazy = false,
--   -- cmd = "Dired",
--   event = "VeryLazy",
--   -- Set up the 'dired' plugin with custom options
--   opts = {
--     path_separator = "/", -- Use '/' as the path separator
--     show_hidden = true, -- Show hidden files
--     show_icons = false, -- Show icons (patched font required)
--     show_banner = false, -- Do not show the banner
--     hide_details = false, -- Show file details by default
--     sort_order = "name", -- Sort files by name by default
--     override_cwd = false, -- Override cwd by default
--
--     -- Define keybindings for various 'dired' actions
--     keybinds = {
--       dired_enter = "<CR>",
--       dired_back = "-",
--       dired_up = "_",
--       dired_rename = "R",
--       -- ... (add more keybindings as needed)
--       dired_quit = "q",
--     },
--
--     -- -- Define colors for different file types and attributes
--     -- colors = {
--     --   DiredDimText = { link = {}, bg = "NONE", fg = "505050", gui = "NONE" },
--     --   DiredDirectoryName = { link = {}, bg = "NONE", fg = "9370DB", gui = "NONE" },
--     --   -- ... (define more colors as needed)
--     --   DiredMoveFile = { link = {}, bg = "NONE", fg = "ff3399", gui = "bold" },
--     -- },
--   },
-- }
