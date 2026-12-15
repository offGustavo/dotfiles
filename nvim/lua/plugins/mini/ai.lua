return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    ai = {
      -- Custom textobjects to be used on top of builtin ones.
      -- For more information with examples, see `:h MiniAi.config`.
      custom_textobjects = {
        -- Tweak argument textobject
        a = require "mini.ai".gen_spec.argument({ brackets = { "%b()" } }),

        -- Makes `aB` equivalent to built-in `al`
        B = require "mini.extra".gen_ai_spec.buffer(),
        -- Makes `iL` equivalent to built-in `il`
        L = require "mini.extra".gen_ai_spec.line(),

        -- -- REF: https://github.com/nvim-mini/mini.nvim/discussions/243
        -- -- This will override default "function call" textobject
        -- f = require"mini.ai".gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        -- c = require"mini.ai".gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
        -- -- This will possibly conflict with textobjects from 'mini.indentscope':
        -- -- If typed quickly (within 'timeoutlen' milliseconds),
        -- -- 'mini.indentscope' will be used, this one otherwise.
        -- i = require"mini.ai".gen_spec.treesitter({ a = "@conditional.outer", i = "@conditional.inner" }),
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
    },
  },
}
