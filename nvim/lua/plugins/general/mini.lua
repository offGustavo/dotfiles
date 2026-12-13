-- vim: foldmethod=marker

---{{{ MiniClue Setup
---@diagnostic disable-next-line: unused-function
local function mini_clue_setup()
  local miniclue = require("mini.clue")
  miniclue.setup({
    triggers = {
      -- Text objects (Visual and Operator-pending modes)
      { mode = { "x", "o" }, keys = "i" },
      { mode = { "x", "o" }, keys = "a" },

      -- Leader triggers
      { mode = { "n", "x" }, keys = "<Leader>" },
      { mode = { "n", "x" }, keys = "<localleader>" },

      -- { mode = { "n", "x" }, keys = "<C-c>" },
      -- `[` and `]` keys
      { mode = "n", keys = "[" },
      { mode = "n", keys = "]" },

      -- Built-in completion
      { mode = "i", keys = "<C-x>" },

      -- `g` key
      { mode = { "n", "x" }, keys = "g" },

      -- Marks
      { mode = { "n", "x" }, keys = "'" },
      { mode = { "n", "x" }, keys = "`" },

      -- Registers
      { mode = { "n", "x" }, keys = '"' },
      { mode = { "i", "c" }, keys = "<C-r>" },

      -- Window commands
      { mode = "n", keys = "<C-w>" },

      -- more keys
      { mode = { "n", "x" }, keys = "c" },
      { mode = { "n", "x" }, keys = "d" },
      { mode = { "n", "x" }, keys = "z" },
      { mode = { "n", "x" }, keys = "Z" },
      { mode = { "n", "x" }, keys = "s" },
      { mode = { "n", "x" }, keys = "S" },
    },
    clues = {
      -- Enhance this by adding descriptions for <Leader> mapping groups
      miniclue.gen_clues.square_brackets(),
      miniclue.gen_clues.builtin_completion(),
      miniclue.gen_clues.g(),
      miniclue.gen_clues.marks(),
      miniclue.gen_clues.registers({
        show_contents = true,
      }),
      miniclue.gen_clues.windows({
        submode_move = true,
        submode_navigate = true,
        submode_resize = true,
      }),
      miniclue.gen_clues.z(),
      { mode = "n", keys = "<Leader>b", desc = "+Buffer" },
      { mode = "n", keys = "<Leader>s", desc = "+Search" },
      { mode = "n", keys = "<Leader>f", desc = "+Find" },
      { mode = "n", keys = "<Leader>g", desc = "+Git" },
      { mode = "n", keys = "<Leader>gc", desc = "+Commit" },
      { mode = "n", keys = "<Leader>c", desc = "+Code" },
      { mode = "n", keys = "<Leader>u", desc = "+Ui" },
      -- TODO: improve this
      { mode = "n", keys = "<Leader>a", desc = "+Align" },
      { mode = "n", keys = "<Leader>o", desc = "+Other" },
      { mode = "n", keys = "<Leader>t", desc = "+Terminal" },
      { mode = "n", keys = "<Leader>r", desc = "+Replace" },
      { mode = "n", keys = "<Leader>n", desc = "+Notes" },
      { mode = "n", keys = "<Leader>h", desc = "+Harpoon" },
      { mode = "n", keys = "<Leader><Tab>", desc = "+Tabs" },
      { mode = "n", keys = "<Leader>l", desc = "+Location List" },
      { mode = "n", keys = "<Leader>L", desc = "+Log" },
      { mode = "n", keys = "<Leader>q", desc = "+Quickfix/Quit" },
    },
  })
end
--- }}}

return {
  "https://github.com/nvim-mini/mini.nvim",
  lazy = true,
  event = "VeryLazy",
  config = function()
    --- {{{ UI
    -- require("mini.statusline").setup()
    -- require("mini.tabline").setup()
    -- require("mini.statuscolumn").setup()

    -- }}}
    -- mini_clue_setup()

    require("mini.extra").setup()
    local icons = require("mini.icons")
    icons.setup({
      -- -- Icon style: 'glyph' or 'ascii'
      -- style = 'ascii',
    })
    icons.mock_nvim_web_devicons()

    --  -- {{{ Git
    --  require("mini.git").setup({})
    --  vim.keymap.set({ "n", "x" }, "<leader>gs", "<Cmd>lua MiniGit.show_at_cursor()<CR>", { desc = "Show at cursor" })
    --  -- Use only HEAD name as summary string
    --  local branch_format_summary = function(data)
    --    -- Utilize buffer-local table summary
    --    local summary = vim.b[data.buf].minigit_summary
    --    vim.b[data.buf].minigit_summary_string = summary.head_name or ""
    --  end
    --  local branch_au_opts = { pattern = "MiniGitUpdated", callback = branch_format_summary }
    --  vim.api.nvim_create_autocmd("User", branch_au_opts)
    -- }}}

    -- {{{ Diff
    local diff_summary = function(data)
      local summary = vim.b[data.buf].minidiff_summary
      local t = {}
      if summary.add > 0 then
        table.insert(t, "+" .. summary.add)
      end
      if summary.change > 0 then
        table.insert(t, "~" .. summary.change)
      end
      if summary.delete > 0 then
        table.insert(t, "-" .. summary.delete)
      end
      vim.b[data.buf].minidiff_summary_string = table.concat(t, " ")
    end
    local diff_au_opts = { pattern = "MiniDiffUpdated", callback = diff_summary }
    vim.api.nvim_create_autocmd("User", diff_au_opts)
    require("mini.diff").setup({
      -- Options for how hunks are visualized
      view = {
        -- Visualization style. Possible values are 'sign' and 'number'.
        -- Default: 'number' if line numbers are enabled, 'sign' otherwise.
        -- style = vim.go.number and 'number' or 'sign',
        style = "sign",
        -- Signs used for hunks with 'sign' view
        -- signs = { add = '▒', change = '▒', delete = '▒' },
        signs = { add = "+", change = "~", delete = "-" },
        -- Priority of used visualization extmarks
        priority = 1,
      },
    })

    vim.cmd("command MiniDiffOverlay lua MiniDiff.toggle_overlay()<Cr>")
    -- }}}

    --- {{{ Ai
    local spec_treesitter = require("mini.ai").gen_spec.treesitter
    require("mini.ai").setup({
      -- Custom textobjects to be used on top of builtin ones.
      -- For more information with examples, see `:h MiniAi.config`.
      custom_textobjects = {
        -- Tweak argument textobject
        a = require("mini.ai").gen_spec.argument({ brackets = { "%b()" } }),

        -- Makes `aB` equivalent to built-in `al`
        B = MiniExtra.gen_ai_spec.buffer(),
        -- Makes `iL` equivalent to built-in `il`
        L = MiniExtra.gen_ai_spec.line(),

        -- -- REF: https://github.com/nvim-mini/mini.nvim/discussions/243
        -- -- This will override default "function call" textobject
        -- f = spec_treesitter({ a = "@function.outer", i = "@function.inner" }),
        -- c = spec_treesitter({ a = "@class.outer", i = "@class.inner" }),
        -- -- This will possibly conflict with textobjects from 'mini.indentscope':
        -- -- If typed quickly (within 'timeoutlen' milliseconds),
        -- -- 'mini.indentscope' will be used, this one otherwise.
        -- i = spec_treesitter({ a = "@conditional.outer", i = "@conditional.inner" }),
      },

      -- Module mappings. Use `''` (empty string) to disable one.
      mappings = {
        -- Main textobject prefixes
        around = "a",
        inside = "i",

        -- Next/last textobjects
        -- NOTE: This (deliberately) overrides Neovim>=0.12 built-in incremental
        -- selection mappings. See `:h MiniAi-default-an-in` for more details.
        around_next = "an",
        inside_next = "in",
        around_last = "al",
        inside_last = "il",

        -- Move cursor to corresponding edge of `a` textobject
        goto_left = "g[",
        goto_right = "g]",
      },

      -- Number of lines within which textobject is searched
      n_lines = 1000,

      -- How to search for object (first inside current line, then inside
      -- neighborhood). One of 'cover', 'cover_or_next', 'cover_or_prev',
      -- 'cover_or_nearest', 'next', 'prev', 'nearest'.
      search_method = "cover_or_nearest",

      -- Whether to disable showing non-error feedback
      -- This also affects (purely informational) helper messages shown after
      -- idle time if user input is required.
      silent = false,
    })

    -- }}}

    -- require("mini.sessions").setup({})

    -- {{{ Surround
    require("mini.surround").setup({
      mappings = {
        add = "ys",
        delete = "ds",
        find = "",
        find_left = "",
        highlight = "",
        replace = "cs",

        -- Add this only if you don't want to use extended mappings
        suffix_last = "",
        suffix_next = "",
      },
      search_method = "cover_or_next",
    })

    -- Remap adding surrounding to Visual mode selection
    vim.keymap.del("x", "ys")
    vim.keymap.set("x", "S", [[:<C-u>lua MiniSurround.add('visual')<CR>]], { silent = true })
    -- Make special mapping for "add surrounding for line"
    vim.keymap.set("n", "yss", "ysl", { remap = true })
    -- }}}

    ---{{{ Move
    require("mini.move").setup({
      mappings = {
        -- Move visual selection in Visual mode. Defaults are Alt (Meta) + hjkl.
        left = "<M-h>",
        right = "<M-l>",
        down = "<M-j>",
        up = "<M-k>",
      },
      -- Options which control moving behavior
      options = {
        -- Automatically reindent selection during linewise vertical move
        reindent_linewise = true,
      },
    })
    --- }}}
    --- {{{ Hipatterns
    local hipatterns = require("mini.hipatterns")
    hipatterns.setup({
      highlighters = {
        -- fixme = { pattern = "FIXME", group = "MiniHipatternsFixme" },
        -- hack = { pattern = "HACK", group = "MiniHipatternsHack" },
        -- todo = { pattern = "TODO", group = "MiniHipatternsTodo" },
        -- note = { pattern = "NOTE", group = "MiniHipatternsNote" },
        -- perf = { pattern = "PERF", group = "MiniIconsPurple" },
        hex_color = hipatterns.gen_highlighter.hex_color(),
      },
    })
    --- }}}

    --- {{{ Pick
    -- if vim.fn.executable("fzf") ~= 1 then
    --   -- -- Centered on screen
    --   -- local win_config = function()
    --   -- local height = math.floor(0.618 * vim.o.lines)
    --   -- local width = math.floor(0.618 * vim.o.columns)
    --   -- return {
    --   -- anchor = "NW",
    --   -- height = height,
    --   -- width = width,
    --   -- row = math.floor(0.5 * (vim.o.lines - height)),
    --   -- col = math.floor(0.5 * (vim.o.columns - width)),
    --   -- }
    --   -- end
    --   -- require("mini.pick").setup({ window = { config = win_config } })
    --   require("mini.pick").setup()
    --   -- vim.ui.select = ui_select_orig
    --   vim.cmd([[
    --     nmap <M-.> :Pick files<Cr>
    --     nmap <M-/> :Pick grep_live<Cr>
    --     nmap <M-,> :Pick buffers<Cr>
    --     nmap <leader>fo :Pick oldfiles<Cr>
    --     nmap <leader>vh :Pick help<Cr>
    --     nmap <leader>bs :Pick buf_lines<Cr>
    --   ]])
    -- end
    --- }}}
    -- require("mini.snippets").setup()

    -- vim.o.pumheight = 8
    -- require("mini.completion").setup()
    -- require("mini.cmdline").setup()

    -- require("mini.files").setup()
    -- vim.keymap.set("n", "<M-e>", function()
    -- require("mini.files").open()
    -- end)

    --- {{{ Align
    require("mini.align").setup({
      -- Module mappings. Use `''` (empty string) to disable one.
      mappings = {
        start = "<leader>a",
        start_with_preview = "<leader>A",
      },

      -- -- Modifiers changing alignment steps and/or options
      -- modifiers = {
      --   -- Main option modifiers
      --   ['s'] = --<function: enter split pattern>,
      --   ['j'] = --<function: choose justify side>,
      --   ['m'] = --<function: enter merge delimiter>,
      --
      --   -- Modifiers adding pre-steps
      --   ['f'] = --<function: filter parts by entering Lua expression>,
      --   ['i'] = --<function: ignore some split matches>,
      --   ['p'] = --<function: pair parts>,
      --   ['t'] = --<function: trim parts>,
      --
      --   -- Delete some last pre-step
      --   ['<BS>'] = --<function: delete some last pre-step>,
      --
      --   -- Special configurations for common splits
      --   ['='] = --<function: enhanced setup for '='>,
      --   [','] = --<function: enhanced setup for ','>,
      --   ['|'] = --<function: enhanced setup for '|'>,
      --   [' '] = --<function: enhanced setup for ' '>,
      -- },

      -- -- Default options controlling alignment process
      -- options = {
      --   split_pattern = '',
      --   justify_side = 'left',
      --   merge_delimiter = '',
      -- },

      -- -- Default steps performing alignment (if `nil`, default is used)
      -- steps = {
      --   pre_split   = {},
      --   split       = nil,
      --   pre_justify = {},
      --   justify     = nil,
      --   pre_merge   = {},
      --   merge       = nil,
      -- },

      -- Whether to disable showing non-error feedback
      -- This also affects (purely informational) helper messages shown after
      -- idle time if user input is required.
      silent = false,
    })
    --- }}}

    -- require("mini.notify").setup()
    -- require("mini.jump").setup()
    -- require("mini.jump2d").setup()
  end,
}
