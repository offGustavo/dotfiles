-- TODO: Make TabTerm use vim.g.tabterm to config
vim.schedule(function()
  local PREFIX = "<M-m>"
  local api = require("offGustavo.TabTerm.api")

  api.setup({
    -- Winbar Config
    separator_right   = "",
    separator_left    = "",
    separator_first   = "",
    center            = true,
    default_highlight = "%#Normal#",
    tab_highlight     = "%#TablineSel#",
    -- Window Config
    vertical_size     = 20,
    float             = false,
    default_maps      = true,
  })

  vim.keymap.set({ "n", "i", "x", "t" }, PREFIX .. "<M-n>", function()
    api.new()
  end, { desc = "TabTerm New" })
  vim.keymap.set({ "n", "i", "x", "t" }, PREFIX .. "<M-k>", function()
    api.close()
  end, { desc = "TabTerm Close" })
  vim.keymap.set({ "n", "i", "x", "t" }, PREFIX .. PREFIX, function()
    api.toggle()
  end, { desc = "TabTerm Toggle" })
  for i = 1, 9, 1 do
    vim.keymap.set({ "n", "i", "x", "t" }, PREFIX .. "<M-" .. i .. ">", function()
      api.go(i)
    end, { desc = "TabTerm Toggle" })
  end
end)
