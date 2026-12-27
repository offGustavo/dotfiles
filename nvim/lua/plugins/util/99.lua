return {
  "https://github.com/ThePrimeagen/99",
  lazy = true,
  config = function()
    local _99 = require("99")
    local basename = vim.fs.basename(vim.uv.cwd())

    _99.setup({
      provider = _99.Providers.ClaudeCodeProvider,
      -- 99's default (claude-sonnet-4-5) is retired and makes claude exit 1
      model = "claude-sonnet-5-5",
      logger = {
        level = _99.DEBUG,
        path = "/tmp/" .. basename .. ".99.debug",
        print_on_error = true,
      },
      -- "blink" needs saghen/blink.compat; native works out of the box
      completion = {
        source = "native",
      },
      md_files = {
        "AGENT.md",
        "AGENTS.md",
        "CLAUDE.md",
      },
    })
  end,
  keys = {
    { "<M-0>", function() require("99").visual() end, mode = "x", desc = "99 Visual" },
    { "<M-0>s", function() require("99").search() end, desc = "99 Search" },
    { "<M-0><M-0>", function() require("99").open() end, desc = "99 Open Last" },
    { "<M-0>x", function() require("99").stop_all_requests() end, desc = "99 Stop Requests" },
    { "<M-0>l", function() require("99").view_logs() end,         desc = "99 Logs" },
    { "<M-0>m", function() require("99.extensions.fzf_lua").select_model() end,    desc = "99 Model" },
    { "<M-0>p", function() require("99.extensions.fzf_lua").select_provider() end, desc = "99 Provider" },
  },
}
