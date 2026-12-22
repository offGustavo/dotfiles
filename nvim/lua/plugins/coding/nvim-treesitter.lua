return {
  "https://github.com/nvim-treesitter/nvim-treesitter",
  enabled = vim.fn.executable("tree-sitter") == 1,
  lazy = true,
  event = "VeryLazy",
  build = function()
    require("nvim-treesitter").update()
  end,
  config = function()
    local ts = require("nvim-treesitter")
    ts.setup({
      install_dir = vim.fn.stdpath("data") .. "/site",
    })

    -- ts.install("all", { summary = false }, { max_jobs = 24 }):wait(1000000)

    local langs = {
      "go",
      "rust",
      "java",
      "javascript",
      "zig",
      "lua",
      "markdown",
      "vim",
      "c",
      "kdl",
      "bash",
      "html",
      "css",
      "json",
      "nix",
    }
    local missing = vim.tbl_filter(function(l)
      return not vim.tbl_contains(ts.get_installed(), l)
    end, langs)
    if #missing > 0 then
      ts.install(missing)
    end
  end,
}
