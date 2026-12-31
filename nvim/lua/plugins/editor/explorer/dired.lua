return {
  -- dir = "~/Projects/dired.lua/",
  "https://github.com/offGustavo/dired.lua",
  dev = true,
  -- Not lazy: loading it costs ~0.2 ms, and it has to be loaded to open
  -- directories (`nvim some/dir`, `:e some/dir`) in Dired.
  lazy = false,
  -- enabled = vim.fn.has("win32") ~= 1,
  opts = {
    show_hidden = true, -- list dotfiles
    group_dirs = true, -- directories first
    sort = "name", -- "name" | "time" | "size" | "extension"
    details = true, -- show permissions/owner/group/size/date
    hijack_netrw = true, -- open directories in Dired, not netrw / nvim.dir

    default_keymaps = true,
    use_evil_keymaps = true,
    keys = {
      q = false,
      gq = "quit",

      H = false,
      gH = "hardlink",

      Y = false,
      gY = "relsymlink",

      g = false,
      gr = "revert",

      G = false,
      gG = "chgrp",

      j = "next_line",
      k = "previous_line",

      M = false,
      ["="] = "chmod",
      ["g="] = "diff",

      Z = false,
      ["<M-z>"] = "compress",

      v = false,
      e = false,
      f = false,

      ["?"] = false,
      ["g?"] = "help",

      J = "create_file",
      i = "wdired",
    },
    wdired_keys = {
      ZZ = "commit", -- :w also commits
      ZQ = "abort",
    },
  },
  keys = {
    { "<M-e>", ":DiredJump<Cr>" },
    { "-", ":DiredJump<Cr>" },
    { "<leader>fd", ":Dired<Cr>" },
  },
}
