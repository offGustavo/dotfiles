-- Highlight yanked / pasted text, and briefly flash text right before it is
---@type integer Augroup id
local group = vim.api.nvim_create_augroup("highlight_operation", { clear = true })
---@type integer Namespace for the pre-delete flash
local ns = vim.api.nvim_create_namespace("highlight_operation.pre_delete")

---@type integer Yank/put highlight duration (ms)
local TIMEOUT = 200
---@type integer Blocking pause before delete/change (ms)
local DELETE_DELAY = 67

--- Our group -> group whose background we borrow.
---@type table<string, string>
local links = {
  HighlightYank = "DiffText",
  HighlightYankSystem = "DiffAdd",
  HighlightCut = "DiffDelete",
}

--- Define HighlightYank, HighlightYankSystem and HighlightCut from the
--- background of their source groups (see `links`).
---@return nil
local function set_highlights()
  for name, source in pairs(links) do
    -- link = false resolves linked groups, otherwise bg can be nil
    local bg = vim.api.nvim_get_hl(0, { name = source, link = false }).bg
    -- Only the background, so the text keeps its syntax colors. If the
    -- colorscheme gives the source no bg, link to it rather than defining an
    -- invisible group. default = true keeps user overrides.
    vim.api.nvim_set_hl(0, name, bg and { bg = bg, default = true } or { link = source, default = true })
  end
end

set_highlights() -- in case this module loads after UIEnter
vim.api.nvim_create_autocmd({ "UIEnter", "ColorScheme" }, {
  group = group,
  callback = set_highlights,
})

--- Did this operation go to the system clipboard? Covers explicit "+ / "*
--- and the unnamed register when 'clipboard' redirects it.
---@param regname string Register name from `v:event.regname` ("" = unnamed)
---@return boolean system True when the register is the system clipboard
local function is_system(regname)
  if regname == "+" or regname == "*" then
    return true
  end
  if regname == "" then
    local cb = vim.o.clipboard
    return cb:find("unnamed", 1, true) ~= nil
  end
  return false
end

--- Is multicursor active in `buf` (cascading or cursors placed)?
---@param buf integer Buffer handle
---@return boolean active True when more than one cursor may receive the edit
local function multicursor_active(buf)
  if vim.v.cascading then
    return true
  end
  -- The namespace may not exist until multicursor is first used
  local mc_ns = vim.api.nvim_get_namespaces()["nvim.multicursor"]
  return mc_ns ~= nil and #vim.api.nvim_buf_get_extmarks(buf, mc_ns, 0, -1, { limit = 1 }) > 0
end

--- Briefly highlight the '[ '] range before it is deleted, blocking for
--- `DELETE_DELAY` ms so the flash is visible. Skipped for macros, multicursor,
--- non-current buffers and empty yanks.
---@param buf integer Buffer handle where the delete happens
---@param ev { regtype: string } `v:event` of the TextYankPost
---@param higroup string Highlight group for the flash
---@return nil
local function flash_before_delete(buf, ev, higroup)
  if
    ev.regtype == "" -- nothing was yanked
    or vim.fn.reg_executing() ~= "" -- don't slow down macros
    or buf ~= vim.api.nvim_get_current_buf() -- e.g. nvim_buf_call from a plugin
    or multicursor_active(buf) -- one pause per cursor adds up
  then
    return
  end

  -- Scope to the current window, like vim.hl.hl_op does, so other windows
  -- showing this buffer don't flash too. Private API: ignore if missing.
  pcall(vim.api.nvim__ns_set, ns, { wins = { vim.api.nvim_get_current_win() } })

  vim.hl.range(buf, ns, higroup, "'[", "']", {
    regtype = ev.regtype,
    inclusive = true,
    priority = vim.hl.priorities.user,
  })
  -- pcall: always clear the flash, even if the redraw errors
  pcall(function()
    vim.cmd.redraw()
    -- Not vim.wait(): it processes scheduled callbacks while textlock is active
    vim.uv.sleep(DELETE_DELAY)
  end)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
end

vim.api.nvim_create_autocmd({ "TextYankPost", "TextPutPost" }, {
  group = group,
  desc = "Highlight yanked, pasted or deleted text",
  ---@param args vim.api.keyset.create_autocmd.callback_args
  ---@return nil
  callback = function(args)
    local ev = vim.v.event
    local system = is_system(ev.regname)

    if args.event == "TextYankPost" and (ev.operator == "d" or ev.operator == "c") then
      flash_before_delete(args.buf, ev, system and "HighlightYankSystem" or "HighlightCut")
    else
      vim.hl.hl_op({
        higroup = system and "HighlightYankSystem" or "HighlightYank",
        timeout = TIMEOUT,
      })
    end
  end,
})
