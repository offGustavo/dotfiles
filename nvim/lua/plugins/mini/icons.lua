return {
  "https://github.com/nvim-mini/mini.nvim",
  optional = true,
  opts = {
    icons = {
      -- Icon style: 'glyph' or 'ascii'
      -- style = 'ascii',
    },
    config_hooks = {
      function()
        require "mini.icons".setup()
        require "mini.icons".mock_nvim_web_devicons()
      end,
    },
  },
}
