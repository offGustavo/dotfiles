-- Put this above your `return` (or above the keys table)
local ns = vim.api.nvim_create_namespace("loclist_marks")

-- Index of the entry on the current line, or nil
local function entry_at_cursor(items)
  local buf = vim.api.nvim_get_current_buf()
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  for i, item in ipairs(items) do
    if item.bufnr == buf and item.lnum == lnum then
      return i
    end
  end
end

local function refresh_marks()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype == "quickfix" then
    return
  end

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i, item in ipairs(vim.fn.getloclist(0)) do
    if item.bufnr == buf and item.lnum > 0 then
      -- pcall: the line may no longer exist
      pcall(vim.api.nvim_buf_set_extmark, buf, ns, item.lnum - 1, 0, {
        sign_text = "●",
        sign_hl_group = "DiagnosticInfo",
        virt_text = { { " [loc " .. i .. "]", "Comment" } },
      })
    end
  end
end

local function add_entry()
  if entry_at_cursor(vim.fn.getloclist(0)) then
    return vim.notify("Linha já está na Location List")
  end
  local pos = vim.api.nvim_win_get_cursor(0)
  vim.fn.setloclist(0, {
    {
      bufnr = vim.api.nvim_get_current_buf(),
      lnum = pos[1],
      col = pos[2] + 1,
      text = vim.api.nvim_get_current_line(),
    },
  }, "a")
  refresh_marks()
  vim.notify("Adicionado à Location List")
end

-- In the list window: deletes the selected entry.
-- In a normal buffer: deletes the entry on the current line.
local function delete_entry()
  local list = vim.fn.getloclist(0, { items = 0, idx = 0 })
  local in_list = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1].loclist == 1
  local target
  if in_list then
    target = vim.fn.line(".")
  else
    target = entry_at_cursor(list.items)
  end
  if not target or not list.items[target] then
    return vim.notify("Nenhuma entrada aqui", vim.log.levels.WARN)
  end

  table.remove(list.items, target)
  local idx = list.idx > target and list.idx - 1 or list.idx
  vim.fn.setloclist(0, {}, "r", {
    items = list.items,
    idx = math.max(1, math.min(idx, #list.items)),
  })

  if in_list and #list.items > 0 then
    vim.api.nvim_win_set_cursor(0, { math.min(target, #list.items), 0 })
  end
  refresh_marks()
  vim.notify("Entrada removida")
end

local function reset_list()
  vim.fn.setloclist(0, {}, "r")
  refresh_marks()
  vim.notify("Location List resetada")
end

-- Jump with wrap-around, without errors on an empty list
local function jump(cmd, wrap)
  if #vim.fn.getloclist(0) == 0 then
    return vim.notify("Location List vazia", vim.log.levels.WARN)
  end
  if not pcall(vim.cmd, cmd) then
    pcall(vim.cmd, wrap)
  end
end

local group = vim.api.nvim_create_augroup("LocListMarks", { clear = true })
vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter" }, {
  group = group,
  callback = refresh_marks,
})
vim.api.nvim_create_autocmd("QuickFixCmdPost", {
  group = group,
  pattern = "l*", -- :lgrep, :lvimgrep, :lmake...
  callback = refresh_marks,
})

vim.keymap.set("n", "<leader>ll", function()
  local count = vim.v.count
  if count > 0 then
    vim.cmd(string.format("%dll", count))
  end
  vim.cmd.lwindow()
end, { desc = "Abrir Location List", silent = true })
vim.keymap.set("n", "<leader>lp", function()
  jump("lprev", "llast")
end, { desc = "Item anterior" })
vim.keymap.set("n", "<leader>ln", function()
  jump("lnext", "lfirst")
end, { desc = "Próximo item" })
vim.keymap.set("n", "<leader>la", add_entry, { desc = "A{ dicionar item" })
vim.keymap.set("n", "<leader>ld", delete_entry, { desc = "Remover item" })
vim.keymap.set("n", "<leader>lr", reset_list, { desc = "Resetar Location List" })
