return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    diff = {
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
    },
    config_hooks = {
      function()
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

        vim.api.nvim_create_user_command("MiniDiffOverlay", function()
          require "mini.diff".toggle_overlay()
        end, { nargs = 0 })
      end,
    },
  },
}
