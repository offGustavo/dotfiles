-- TODO: remover quando 0.13 ser estavel
if vim.fn.has("nvim-0.13") == 1 then
  return
end

--- Alias to vim.keymap.set
local map = require("functions.map")
local MultiCursor = require("config.multicursor.api")
--- Create custom ex command
--- @param cmd string
--- @param action string
local command = function(cmd, action)
  vim.cmd(string.format("command! %s %s", cmd, action))
end

map {
  {
    "<C-[>",
    function()
      MultiCursor.clear(0)
    end,
    expr = true,
    desc = "Clear MultiCursor",
  },
  {
    { "n", "x" },
    "<M-q>",
    function()
      MultiCursor.toggle(vim.pos.cursor())
    end,
    desc = "Add/Remove cursors",
  },
  { { "n", "x" }, "<C-S-L>", ":norm! zq*<Cr>", desc = "Expand search" },
  {
    "n",
    "<C-S-J>",
    function()
      MultiCursor.actions.line_add(1)
    end,
    desc = "Cursors: add below",
  },
  {
    "n",
    "<C-S-K>",
    function()
      MultiCursor.actions.line_add(-1)
    end,
    desc = "Cursors: add above",
  },
  {
    { "n", "x" },
    "<M-n>",
    function()
      MultiCursor.actions.match_add(1)
    end,
    desc = "Cursors: add match next",
  },
  {
    { "n", "x" },
    "<M-p>",
    function()
      MultiCursor.actions.match_add(-1)
    end,
    desc = "Cursors: add match previous",
  },
  {
    { "n", "x" },
    "<C-n>",
    function()
      MultiCursor.actions.match_skip(1)
    end,
    desc = "Cursors: skip match next",
  },
  {
    { "n", "x" },
    "<C-p>",
    function()
      MultiCursor.actions.match_skip(-1)
    end,
    desc = "Cursors: skip match previous",
  },
  {
    { "n", "x" },
    "<C-m>",
    function()
      MultiCursor.actions.align()
    end,
    desc = "Toggle lock cursor",
  },
}

command("MultiCursorAlign", "lua MultiCursor.actions.align()")
