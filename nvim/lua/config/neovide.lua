local neovide_group = vim.api.nvim_create_augroup("Fish.neovide", { clear = false })

local font_size = 12
---@param amount integer
---@param log boolean
local function set_font_size(amount, log)
  if amount == 0 then
    font_size = 12
  else
    font_size = font_size + amount
  end
  if vim.uv.os_uname().sysname == "Windows_NT" then
    vim.o.guifont = "JetbrainsMonoNL Nerd Font Propo:h" .. font_size
    if log then
      print("Font Size: " .. font_size)
    end
  else
    vim.o.guifont = "JetbrainsmonoNL NF:h" .. font_size
    if log then
      print("Font Size: " .. font_size)
    end
  end
end

-------------
-- NEOVIDE --
-------------
vim.g.neovide_padding_top = 0
vim.g.neovide_padding_bottom = 0
vim.g.neovide_padding_right = 8
vim.g.neovide_padding_left = 8

vim.api.nvim_create_autocmd("Colorscheme", {
  group = neovide_group,
  callback = function()
    local hl = vim.api.nvim_get_hl
    vim.g.neovide_title_background_color = string.format("%x", hl(0, { name = "Normal" }).bg)
    vim.g.neovide_title_text_color = string.format("%x", hl(0, { name = "Normal" }).fg)
  end,
})

vim.api.nvim_create_autocmd("UiEnter", {
  group = neovide_group,
  callback = function()
    vim.cmd("cd ~")
  end,
})

vim.keymap.set({ "i", "v", "n", "c" }, "<C-+>", function()
  set_font_size(1, true)
end, { desc = "Increase Font Size in neovide", silent = true })
vim.keymap.set({ "i", "v", "n", "c" }, "<C-_>", function()
  set_font_size(-1, true)
end, { desc = "Decrease Font Size in neovide", silent = true })
vim.keymap.set({ "i", "v", "n", "c" }, "<C-S-BS>", function()
  set_font_size(0, true)
end, { desc = "Restore Font Size in neovide", silent = true })


vim.keymap.set("n", "<C-Tab>", ":tabnext<CR>")
vim.keymap.set("n", "<C-S-Tab>", ":tabprev<CR>")
vim.keymap.set("n", "<C-S-T>", ":tabnew | term<CR>") -- TODO: this term should change the cwd for the buffer
vim.keymap.set("n", "<C-S-Q>", ":tabclose!<CR>")
vim.keymap.set("n", "<C-S-W>", ":bd!<CR>")
vim.keymap.set("n", "<C-S-Cr>", ":hor term<CR>")

set_font_size(0, false)
