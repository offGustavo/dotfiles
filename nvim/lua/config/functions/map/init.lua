---Define keymaps in bulk.
---
---See `Fish.keymap_set` for the spec format, `{i}` range expansion and lazy loading.
---@param maps KeymapSpec[]
---@param now? boolean
---@usage lua
--- map {
---   { "<leader>w", "<cmd>w<cr>", desc = "Save" },
---   { "i", "jk", "<esc>" },
---   { "<leader>{i}", "<cmd>b{i}<cr>", range = { 1, 9 }, desc = "Buffer {i}" },
--- }
return function(maps, now)
  if now then
    require("config.functions.map.keymap_set").set_keymap(maps)
    return
  end
  vim.schedule(function()
    require("config.functions.map.keymap_set").set_keymap(maps)
  end)
end
