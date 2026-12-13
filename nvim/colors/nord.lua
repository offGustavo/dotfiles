-- nord16: a small base16 Nord colorscheme with dark and light variants
-- Install: ~/.config/nvim/colors/nord16.lua

local palettes = {
  dark = {
    base00 = "#2E3440", base01 = "#3B4252", base02 = "#434C5E", base03 = "#4C566A",
    base04 = "#D8DEE9", base05 = "#E5E9F0", base06 = "#ECEFF4", base07 = "#8FBCBB",
    base08 = "#BF616A", base09 = "#D08770", base0A = "#EBCB8B", base0B = "#A3BE8C",
    base0C = "#88C0D0", base0D = "#81A1C1", base0E = "#B48EAD", base0F = "#5E81AC",
    comment = "#6F7D99", -- base03 is too faint for comments
  },
  -- Nord has no official base16 light palette, so accents are darkened for contrast
  light = {
    base00 = "#ECEFF4", base01 = "#E5E9F0", base02 = "#D8DEE9", base03 = "#AEB7C8",
    base04 = "#4C566A", base05 = "#2E3440", base06 = "#3B4252", base07 = "#29716F",
    base08 = "#99324B", base09 = "#A34A2A", base0A = "#7D5F16", base0B = "#4A6B35",
    base0C = "#216A7A", base0D = "#3B66A0", base0E = "#845080", base0F = "#4A6491",
    comment = "#636F87",
  },
}

vim.cmd.highlight("clear")
vim.g.colors_name = "nord16"

local c = palettes[vim.o.background]

local function hl(group, opts)
  vim.api.nvim_set_hl(0, group, opts)
end

local groups = {
  -- UI
  Normal       = { fg = c.base05, bg = c.base00 },
  NormalFloat  = { fg = c.base05, bg = c.base01 },
  FloatBorder  = { fg = c.base03, bg = c.base01 },
  Cursor       = { fg = c.base00, bg = c.base05 },
  CursorLine   = { bg = c.base01 },
  CursorColumn = { bg = c.base01 },
  ColorColumn  = { bg = c.base01 },
  LineNr       = { fg = c.base03 },
  CursorLineNr = { fg = c.base0C, bold = true },
  SignColumn   = { bg = c.base00 },
  Visual       = { bg = c.base02 },
  Search       = { fg = c.base00, bg = c.base0A },
  IncSearch    = { fg = c.base00, bg = c.base09 },
  CurSearch    = { link = "IncSearch" },
  MatchParen   = { bg = c.base02, bold = true },
  StatusLine   = { fg = c.base05, bg = c.base02 },
  StatusLineNC = { fg = c.base04, bg = c.base01 },
  WinBar       = { fg = c.base05, bold = true },
  WinBarNC     = { fg = c.comment },
  WinSeparator = { fg = c.base02 },
  TabLine      = { fg = c.base04, bg = c.base01 },
  TabLineSel   = { fg = c.base00, bg = c.base0D },
  TabLineFill  = { bg = c.base01 },
  Pmenu        = { fg = c.base05, bg = c.base01 },
  PmenuSel     = { bg = c.base02, bold = true },
  PmenuMatch   = { fg = c.base0C, bold = true },
  PmenuSbar    = { bg = c.base01 },
  PmenuThumb   = { bg = c.base03 },
  Folded       = { fg = c.comment, bg = c.base01 },
  NonText      = { fg = c.base03 },
  Whitespace   = { fg = c.base03 },
  Directory    = { fg = c.base0D },
  Title        = { fg = c.base0C, bold = true },
  ErrorMsg     = { fg = c.base08 },
  WarningMsg   = { fg = c.base0A },
  MoreMsg      = { fg = c.base0B },
  Question     = { fg = c.base0B },

  -- Syntax
  Comment      = { fg = c.comment, italic = true },
  Constant     = { fg = c.base09 },
  String       = { fg = c.base0B },
  Number       = { fg = c.base0E },
  Boolean      = { fg = c.base09 },
  Identifier   = { fg = c.base05 },
  Function     = { fg = c.base0C },
  Statement    = { fg = c.base0D },
  Operator     = { fg = c.base0D },
  PreProc      = { fg = c.base0F },
  Type         = { fg = c.base07 },
  Special      = { fg = c.base0C },
  Delimiter    = { fg = c.base04 },
  Todo         = { fg = c.base00, bg = c.base0A, bold = true },
  Error        = { fg = c.base08 },

  -- Treesitter overrides (the rest link to the groups above)
  ["@variable"]         = { fg = c.base05 },
  ["@variable.builtin"] = { fg = c.base0D },

  -- Diagnostics
  DiagnosticError = { fg = c.base08 },
  DiagnosticWarn  = { fg = c.base0A },
  DiagnosticInfo  = { fg = c.base0C },
  DiagnosticHint  = { fg = c.base0D },
  DiagnosticOk    = { fg = c.base0B },

  -- Diff / git
  Added      = { fg = c.base0B },
  Changed    = { fg = c.base0A },
  Removed    = { fg = c.base08 },
  DiffAdd    = { fg = c.base0B, bg = c.base01 },
  DiffChange = { bg = c.base01 },
  DiffDelete = { fg = c.base08, bg = c.base01 },
  DiffText   = { fg = c.base0A, bg = c.base02 },
}

for group, opts in pairs(groups) do
  hl(group, opts)
end

for level, color in pairs({ Error = c.base08, Warn = c.base0A, Info = c.base0C, Hint = c.base0D }) do
  hl("DiagnosticUnderline" .. level, { undercurl = true, sp = color })
end

-- :terminal colors
local term = {
  c.base01, c.base08, c.base0B, c.base0A, c.base0D, c.base0E, c.base0C, c.base05,
  c.base03, c.base08, c.base0B, c.base0A, c.base0D, c.base0E, c.base07, c.base06,
}
for i, color in ipairs(term) do
  vim.g["terminal_color_" .. (i - 1)] = color
end
