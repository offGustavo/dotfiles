return {
  "offGustavo/shibuya.nvim/",
  dev = true,
  lazy = false,
  config = function()
    require("functions.colorscheme").colorscheme({
      dark = "shibuya",
      light = "shibuya-day",
    })
  end,
}
