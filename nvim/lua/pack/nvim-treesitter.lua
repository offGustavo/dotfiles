if vim.fn.executable("tree-sitter") ~= 1 then
  return
end

vim.schedule(function()
  vim.pack.add({
    "https://github.com/nvim-treesitter/nvim-treesitter",
  })
  local ts = require("nvim-treesitter")
  ts.setup({
    install_dir = vim.fn.stdpath("data") .. "/site",
  })

  -- ts.install("all", { summary = false }, { max_jobs = 24 }):wait(1000000)

  ts.install({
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
  }):wait(300000) -- max. 5 minutes

  ts.update()
end)
