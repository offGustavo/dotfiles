vim.schedule(function()
  local map = require("functions.map")
  vim.cmd.packadd("fzf-lua")
  require("fzf-lua").setup({
    {
      "ivy",
      -- "telescope",
      -- "fzf-native",
      -- "hide",
    },
    -- Window options for Ivy layout
    winopts = {
      -- Ivy style: no floating window borders
      -- border = "none",
      -- Height relative to screen (use full height)
      height = 1.0,
      -- Width relative to screen
      width = 1.0,
      -- Row position: 1.0 pushes it to bottom
      row = 1.0,
      -- Column position
      col = 0.5,
      -- Preview options
      preview = {
        hidden = true,
        -- Preview window position (ivy style: preview above results)
        vertical = "up:70%",
        -- Preview border
        border = "none",
        -- Preview layout
        layout = "vertical",
      },
      -- Disable Treesitter in the picker window for performance
      treesitter = Fish.highlight_state,
    },
    ui_select = {
      winopts = {
        height = 0.3,
      },
    },
    colorschemes = {
      winopts = { height = 0.30, width = 0.70, col = 1.0, row = 1.0, backdrop = false },
    },
    keymap = {
      -- Below are the default binds, setting any value in these tables will override
      -- the defaults, to inherit from the defaults change [1] from `false` to `true`
      builtin = {
        -- neovim `:tmap` mappings for the fzf win
        true, -- uncomment to inherit all the below in your custom config
        -- ["<M-Esc>"]     = "hide",     -- hide fzf-lua, `:FzfLua resume` to continue
        -- ["<F1>"]        = "toggle-help",
        -- ["<F2>"]        = "toggle-fullscreen",
        -- -- Only valid with the 'builtin' previewer
        -- ["<F3>"]        = "toggle-preview-wrap",
        ["<M-o>"] = "toggle-preview",
        -- -- Rotate preview clockwise/counter-clockwise
        -- ["<F5>"]        = "toggle-preview-cw",
        -- -- Preview toggle behavior default/extend
        -- ["<F6>"]        = "toggle-preview-behavior",
        -- -- `ts-ctx` binds require `nvim-treesitter-context`
        -- ["<F7>"]        = "toggle-preview-ts-ctx",
        -- ["<F8>"]        = "preview-ts-ctx-dec",
        -- ["<F9>"]        = "preview-ts-ctx-inc",
        -- ["<S-Left>"]    = "preview-reset",
        -- ["<S-down>"]    = "preview-page-down",
        -- ["<S-up>"]      = "preview-page-up",
        -- ["<M-S-down>"]  = "preview-down",
        -- ["<M-S-up>"]    = "preview-up",
      },
      fzf = {
        -- fzf '--bind=' options
        true, -- uncomment to inherit all the below in your custom config
        -- ["ctrl-z"]      = "abort",
        -- ["ctrl-u"]      = "unix-line-discard",
        -- ["page-down"]      = "half-page-down",
        -- ["page-up"]      = "half-page-up",
        -- ["ctrl-a"]      = "beginning-of-line",
        -- ["ctrl-e"]      = "end-of-line",
        -- ["alt-a"]       = "toggle-all",
        -- ["home"]       = "first",
        -- ["end"]       = "last",
        -- -- Only valid with fzf previewers (bat/cat/git/etc)
        -- ["f3"]          = "toggle-preview-wrap",
        -- ["f4"]          = "toggle-preview",
        -- ["shift-down"]  = "preview-page-down",
        -- ["shift-up"]    = "preview-page-up",
      },
    },
    fzf_opts = {
      ["--sort"] = true,
      ["--tiebreak"] = "chunk,length",
    },
    fzf_colors = {
      true, -- inherit fzf colors that aren't specified below from
    },
    hls = {
      preview_border = "EndOfBuffer",
      border = "EndOfBuffer",
    },
  })

  map {
    { "<M-.>", "<Cmd>FzfLua files<Cr>", desc = "Find" },
    { "<M-/>", "<Cmd>FzfLua live_grep<Cr>", desc = "Grep" },
    { "<M-,>", "<cmd>FzfLua buffers sort_mru=true sort_lastused=true<cr>", desc = "Buffers" },
    -- Builtin
    { "<leader>fa", "<Cmd>FzfLua<Cr>", desc = "Builtin" },
    -- Find
    { "<leader>f.", "<Cmd>FzfLua global<Cr>", desc = "Global" },
    {
      "<leader>,",
      "<cmd>FzfLua buffers sort_mru=true sort_lastused=true<cr>",
      desc = "Switch Buffer",
    },
    { "<leader>/", "<cmd>FzfLua live_grep<Cr>", desc = "Grep (Root Dir)" },
    { "<leader>:", "<cmd>FzfLua command_history<cr>", desc = "Command History" },
    { "<leader><space>", "<cmd>FzfLua files<Cr>", desc = "Find Files (Root Dir)" },
    -- find
    { "<leader>fb", "<cmd>FzfLua buffers sort_mru=true sort_lastused=true<cr>", desc = "Buffers" },
    { "<leader>fB", "<cmd>FzfLua buffers<cr>", desc = "Buffers (all)" },
    {
      "<leader>fc",
      function()
        require("fzf-lua").files({ cwd = vim.fn.stdpath("config") })
      end,
      desc = "Find Config File",
    },
    { "<leader>ff", "<cmd>FzfLua files<Cr>", desc = "Find Files (Root Dir)" },
    -- { "<leader>fF", LazyVim.pick("files", { root = false }), desc = "Find Files (cwd)" },
    { "<leader>fg", "<cmd>FzfLua git_files<cr>", desc = "Find Files (git-files)" },
    { "<leader>fr", "<cmd>FzfLua oldfiles<cr>", desc = "Recent" },
    { "<leader>fo", "<cmd>FzfLua oldfiles<cr>", desc = "Oldfiles" },
    {
      "<leader>fR",
      function()
        require("fzf-lua").oldfiles({ cwd = vim.uv.cwd() })
      end,
      desc = "Recent (cwd)",
    },
    -- git
    { "<leader>gc", "<cmd>FzfLua git_commits<CR>", desc = "Commits" },
    { "<leader>gd", "<cmd>FzfLua git_diff<cr>", desc = "Git Diff (files)" },
    { "<leader>gl", "<cmd>FzfLua git_commits<CR>", desc = "Commits" },
    { "<leader>gs", "<cmd>FzfLua git_status<CR>", desc = "Status" },
    { "<leader>gS", "<cmd>FzfLua git_stash<cr>", desc = "Git Stash" },
    -- search
    { '<leader>s"', "<cmd>FzfLua registers<cr>", desc = "Registers" },
    { "<leader>s/", "<cmd>FzfLua search_history<cr>", desc = "Search History" },
    { "<leader>sa", "<cmd>FzfLua autocmds<cr>", desc = "Auto Commands" },
    { "<leader>sb", "<cmd>FzfLua lines<cr>", desc = "Buffer Lines" },
    { "<leader>sc", "<cmd>FzfLua command_history<cr>", desc = "Command History" },
    { "<leader>sC", "<cmd>FzfLua commands<cr>", desc = "Commands" },
    { "<leader>sd", "<cmd>FzfLua diagnostics_workspace<cr>", desc = "Diagnostics" },
    { "<leader>sD", "<cmd>FzfLua diagnostics_document<cr>", desc = "Buffer Diagnostics" },
    {
      "<leader>sg",
      function()
        require("fzf-lua").live_grep()
      end,
      desc = "Grep (Root Dir)",
    },
    {
      "<leader>sG",
      function()
        require("fzf-lua").live_grep({ cwd = vim.fn.expand("%:h") })
      end,
      desc = "Grep (Root Dir)",
    },
    { "<leader>sh", "<cmd>FzfLua help_tags<cr>", desc = "Help Pages" },
    { "<leader>sH", "<cmd>FzfLua highlights<cr>", desc = "Search Highlight Groups" },
    { "<leader>sj", "<cmd>FzfLua jumps<cr>", desc = "Jumplist" },
    { "<leader>sk", "<cmd>FzfLua keymaps<cr>", desc = "Key Maps" },
    { "<leader>sl", "<cmd>FzfLua loclist<cr>", desc = "Location List" },
    { "<leader>sM", "<cmd>FzfLua man_pages<cr>", desc = "Man Pages" },
    { "<leader>sm", "<cmd>FzfLua marks<cr>", desc = "Jump to Mark" },
    { "<leader>sR", "<cmd>FzfLua resume<cr>", desc = "Resume" },
    { "<leader>sq", "<cmd>FzfLua quickfix<cr>", desc = "Quickfix List" },
    {
      "<leader>sw",
      function()
        require("fzf-lua").grep_cword()
      end,
      desc = "Grep <cword>",
    },
    {
      "<leader>sw",
      function()
        require("fzf-lua").live_grep({
          regex = require("fzf-lua").utils.get_visual_selection(),
        })
      end,
      mode = "x",
    },

    {
      "<leader>sW",
      function()
        require("fzf-lua").grep_cword({
          cwd = vim.fn.expand("%:h"),
        })
      end,
      desc = "Grep <cword> (cwd)",
    },
    {
      "<leader>sW",
      function()
        require("fzf-lua").live_grep({
          cwd = vim.fn.expand("%:h"),
          regex = require("fzf-lua").utils.get_visual_selection(),
        })
      end,
      mode = "x",
      desc = "Grep <cword> (cwd)",
    },
    {
      "<leader>uC",
      function()
        require("fzf-lua").colorschemes()
      end,
      desc = "Colorscheme with Preview",
    },
    {
      "<leader>ss",
      function()
        require("fzf-lua").lsp_document_symbols()
      end,
      desc = "Goto Symbol",
    },
    {
      "<leader>sS",
      function()
        require("fzf-lua").lsp_live_workspace_symbols()
      end,
      desc = "Goto Symbol (Workspace)",
    },
  }
end)
