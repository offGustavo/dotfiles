return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    -- Enable MiniGit in plugins.general.mini.init
    git = {},
    init_hooks = {
      function()
        -- Use only HEAD name as summary string
        local branch_format_summary = function(data)
          -- Utilize buffer-local table summary
          local summary = vim.b[data.buf].minigit_summary
          vim.b[data.buf].minigit_summary_string = summary.head_name or ""
        end
        local branch_au_opts = { pattern = "MiniGitUpdated", callback = branch_format_summary }
        vim.api.nvim_create_autocmd("User", branch_au_opts)
      end,
    },
  },
  keys = {
    { "<leader>gs", "<Cmd>lua MiniGit.show_at_cursor()<CR>", mode = { "n", "x" }, desc = "Show at cursor" },
  },
}
