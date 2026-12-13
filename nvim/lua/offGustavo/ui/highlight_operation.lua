local group = vim.api.nvim_create_augroup("highlight_operation", { clear = true })
local ns = vim.api.nvim_create_namespace("highlight_operation.pre_delete")

local TIMEOUT = 200     -- yank/put highlight (ms)
local DELETE_DELAY = 67 -- blocking pause before delete/change (ms)

local function set_highlights()
  local links = {
    HighlightYank = "DiffText",
    HighlightYankSystem = "DiffAdd",
    HighlightCut = "DiffDelete",
  }
  for name, source in pairs(links) do
    -- link = false resolves linked groups, otherwise bg can be nil
    local bg = vim.api.nvim_get_hl(0, { name = source, link = false }).bg
    vim.api.nvim_set_hl(0, name, { bg = bg })
  end
end

set_highlights() -- in case this module loads after UIEnter
vim.api.nvim_create_autocmd({ "UIEnter", "ColorScheme" }, {
  group = group,
  callback = set_highlights,
})

local function multicursor_active(buf)
  -- The namespace may not exist until multicursor is first used
  local mc_ns = vim.api.nvim_get_namespaces()["nvim.multicursor"]
  return mc_ns ~= nil
    and #vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, { limit = 1 }) > 0
end

local function flash_before_delete(buf, ev, higroup)
  -- Don't slow down macros
  if vim.fn.reg_executing() ~= "" or multicursor_active(buf) then
    return
  end

  vim.hl.range(buf, ns, higroup, "'[", "']", {
    regtype = ev.regtype,
    inclusive = true,
  })
  vim.cmd.redraw()
  -- Not vim.wait(): it processes scheduled callbacks while textlock is active
  vim.uv.sleep(DELETE_DELAY)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  group = group,
  desc = "Highlight yanked, pasted or deleted text",
  callback = function(args)
    local ev = vim.v.event
    local system = ev.regname == "+"
    local removing = args.event == "TextYankPost"
      and (ev.operator == "d" or ev.operator == "c")

    if removing then
      flash_before_delete(args.buf, ev, system and "HighlightYankSystem" or "HighlightCut")
    else
      vim.hl.hl_op({
        higroup = system and "HighlightYankSystem" or "HighlightYank",
        timeout = TIMEOUT,
      })
    end
  end,
})
