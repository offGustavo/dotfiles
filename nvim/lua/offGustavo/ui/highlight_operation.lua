-- TODO: remove when 0.13 become stable
if vim.fn.has("nvim-0.13") ~= 1 then
  return
end

-- TODO: Improve and fix this module
vim.api.nvim_create_autocmd({ "UiEnter", "ColorScheme" }, {
  pattern = "*",
  callback = function()
    vim.api.nvim_set_hl(0, "HighlightYank", { bg = vim.api.nvim_get_hl(0, { name = "DiffText" }).bg })
    vim.api.nvim_set_hl(0, "HighlightYankSystem", { bg = vim.api.nvim_get_hl(0, { name = "DiffAdd" }).bg })
    vim.api.nvim_set_hl(0, "HighlightCut", { bg = vim.api.nvim_get_hl(0, { name = "DiffDelete" }).bg })
  end,
})

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  desc = "Highlight yanked or pasted text with different colors based on register",
  group = Fish.augroup, -- TODO: change this to "highlight_operation"
  callback = function()
    local hl = vim.v.event.regname == "+" and "HighlightYankSystem" or "HighlightYank"
    vim.hl.hl_op({ higroup = hl, timeout = 200 })
  end,
})

local ns = vim.api.nvim_create_namespace("pre_delete_hl")

local function multicursor_active(buf)
  -- The namespace may not exist until multicursor is first used,
  -- so look it up on every call instead of caching it.
  local mc_ns = vim.api.nvim_get_namespaces()["nvim.multicursor"]
  if not mc_ns then
    return false
  end
  return #vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, { limit = 1 }) > 0
end

vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight text about to be deleted",
  group = vim.api.nvim_create_augroup("PreDeleteHighlight", { clear = true }),
  callback = function(args)
    local ev = vim.v.event
    if ev.operator ~= "d" and ev.operator ~= "c" then
      return
    end
    if multicursor_active(args.buf) then
      return
    end

    local hl = ev.regname == "+" and "HighlightYankSystem" or "HighlightCut"
    vim.hl.range(0, ns, hl, "'[", "']", {
      regtype = ev.regtype:sub(1, 1),
      inclusive = true,
    })
    vim.cmd.redraw()
    vim.wait(67)
    vim.api.nvim_buf_clear_namespace(0, ns, 0, -1)
  end,
})
