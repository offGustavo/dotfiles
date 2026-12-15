return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    files = {},
  },
  keys = {
    {
      "<M-e>",
      function()
        require("mini.files").open()
      end,
      desc = "Open mini.files",
    },
  },
}
