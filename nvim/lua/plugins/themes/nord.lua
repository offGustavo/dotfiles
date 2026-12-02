return {
  "https://github.com/shaunsingh/nord.nvim",
  lazy = false,
  config = function()
    vim.cmd.colorscheme("nord")
  end,
}

--   return {
--   "dupeiran001/nord.nvim",
--   lazy = false,
--   priority = 1000,
--   config = function()
--     require("nord").setup()
--     colorscheme({
--       dark = "nord",
--       light = "default",
--     })
--   end,
-- }
