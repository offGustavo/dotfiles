-- Shibuya: Tokyo Night palette, "nocolor" syntax.
-- Only keywords (accent), strings (green) and comments stand out.
-- Used by colors/shibuya.lua (night) and colors/shibuya-day.lua (day).

local palettes = {
  night = {
    background = "dark",
    bg = "#1a1b26",
    bg_dark = "#16161e",
    bg_float = "#1f2335",
    bg_hl = "#292e42",
    visual = "#283457",
    search = "#3d59a1",
    fg = "#c0caf5",
    fg_light = "#eef0fc",
    fg_dark = "#a9b1d6",
    fg_gutter = "#3b4261",
    muted = "#737aa2",
    comment = "#8089b3",
    accent = "#7aa2f7",
    red = "#f7768e",
    orange = "#ff9e64",
    yellow = "#e0af68",
    green = "#9ece6a",
    teal = "#1abc9c",
    cyan = "#7dcfff",
    blue = "#7aa2f7",
    purple = "#bb9af7",
    diff_add = "#20303b",
    diff_change = "#1f2231",
    diff_delete = "#37222c",
    diff_text = "#394b70",
  },
  day = {
    background = "light",
    bg = "#e1e2e7",
    bg_dark = "#d0d5e3",
    bg_float = "#d0d5e3",
    bg_hl = "#c4c8da",
    visual = "#b7c1e3",
    search = "#a1b3f0",
    fg = "#3760bf",
    fg_light = "#1f3a7a",
    fg_dark = "#6172b0",
    fg_gutter = "#a8aecb",
    muted = "#68709a",
    comment = "#7c84ad",
    accent = "#9854f1", -- blue on a blue fg reads poorly; use purple
    red = "#f52a65",
    orange = "#b15c00",
    yellow = "#8c6c3e",
    green = "#587539",
    teal = "#118c74",
    cyan = "#007197",
    blue = "#2e7de9",
    purple = "#9854f1",
    diff_add = "#c8d6d5",
    diff_change = "#d5d9e4",
    diff_delete = "#e0cdd4",
    diff_text = "#a9bce6",
  },
}

--- @param variant "night"|"day"
return function(variant)
  local p = palettes[variant]

  vim.cmd("highlight clear")
  vim.o.background = p.background
  vim.g.colors_name = variant == "day" and "shibuya-day" or "shibuya"

  local normal = { link = "Normal" }
  local groups = {
    -- Editor
    Normal = { fg = p.fg, bg = p.bg },
    NormalFloat = { fg = p.fg, bg = p.bg_float },
    FloatBorder = { fg = p.fg_gutter, bg = p.bg_float },
    FloatTitle = { fg = p.blue, bg = p.bg_float, bold = true },
    Cursor = { fg = p.bg, bg = p.fg },
    CursorLine = { bg = p.bg_hl },
    CursorColumn = { bg = p.bg_hl },
    ColorColumn = { bg = p.bg_dark },
    LineNr = { fg = p.fg_gutter },
    CursorLineNr = { fg = p.orange, bold = true },
    SignColumn = { fg = p.fg_gutter },
    FoldColumn = { fg = p.comment },
    Folded = { fg = p.blue, bg = p.bg_hl },
    EndOfBuffer = { fg = p.bg },
    NonText = { fg = p.fg_gutter },
    Whitespace = { fg = p.fg_gutter },
    SpecialKey = { fg = p.fg_gutter },
    Conceal = { fg = p.muted },
    Directory = { fg = p.blue },
    Title = { fg = p.fg_light, bold = true },
    MatchParen = { fg = p.orange, bold = true },
    Visual = { bg = p.visual },
    Search = { fg = p.fg, bg = p.search },
    IncSearch = { fg = p.bg, bg = p.orange },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = p.bg, bg = p.red },
    WinSeparator = { fg = p.bg_dark, bold = true },
    StatusLine = { fg = p.fg_dark, bg = p.bg_dark },
    StatusLineNC = { fg = p.fg_gutter, bg = p.bg_dark },
    TabLine = { fg = p.muted, bg = p.bg_dark },
    TabLineFill = { bg = p.bg_dark },
    TabLineSel = { fg = p.bg, bg = p.blue },
    Pmenu = { fg = p.fg, bg = p.bg_float },
    PmenuSel = { bg = p.bg_hl, bold = true },
    PmenuThumb = { bg = p.fg_gutter },
    PmenuMatch = { fg = p.cyan },
    QuickFixLine = { bg = p.visual, bold = true },
    ModeMsg = { fg = p.fg_dark, bold = true },
    MoreMsg = { fg = p.blue },
    Question = { fg = p.blue },
    ErrorMsg = { fg = p.red },
    WarningMsg = { fg = p.yellow },
    SpellBad = { sp = p.red, undercurl = true },
    SpellCap = { sp = p.yellow, undercurl = true },
    SpellLocal = { sp = p.cyan, undercurl = true },
    SpellRare = { sp = p.purple, undercurl = true },

    -- Syntax: treesitter captures link to these by default
    Comment = { fg = p.comment },
    String = { fg = p.green },
    Character = { fg = p.green },
    Statement = { fg = p.accent },
    Include = { fg = p.accent },
    StorageClass = { fg = p.accent },
    Tag = { fg = p.accent },
    Label = normal,
    Operator = normal,
    Delimiter = normal,
    Constant = normal,
    Identifier = normal,
    Function = normal,
    PreProc = normal,
    Type = normal,
    Special = normal,
    Underlined = { underline = true },
    Error = { fg = p.red },
    Todo = { fg = p.fg, bold = true },

    -- Treesitter groups whose defaults would add color back
    ["@variable"] = normal,
    ["@string.special"] = { fg = p.green },
    ["@string.special.url"] = { fg = p.green, underline = true },
    ["@string.documentation"] = { fg = p.comment },
    ["@tag.builtin"] = { link = "Tag" },
    ["@markup.link"] = { fg = p.accent },
    ["@markup.list"] = { fg = p.accent },
    ["@markup.raw"] = { fg = p.green },
    ["@markup.quote"] = { fg = p.comment },

    -- Diff / git
    DiffAdd = { bg = p.diff_add },
    DiffChange = { bg = p.diff_change },
    DiffDelete = { bg = p.diff_delete },
    DiffText = { bg = p.diff_text },
    Added = { fg = p.green },
    Changed = { fg = p.blue },
    Removed = { fg = p.red },

    -- Diagnostics
    DiagnosticError = { fg = p.red },
    DiagnosticWarn = { fg = p.yellow },
    DiagnosticInfo = { fg = p.cyan },
    DiagnosticHint = { fg = p.teal },
    DiagnosticOk = { fg = p.green },
    DiagnosticUnnecessary = { fg = p.comment },
    DiagnosticUnderlineError = { sp = p.red, undercurl = true },
    DiagnosticUnderlineWarn = { sp = p.yellow, undercurl = true },
    DiagnosticUnderlineInfo = { sp = p.cyan, undercurl = true },
    DiagnosticUnderlineHint = { sp = p.teal, undercurl = true },

    -- LSP
    LspReferenceText = { bg = p.bg_hl },
    LspReferenceRead = { bg = p.bg_hl },
    LspReferenceWrite = { bg = p.bg_hl },
    LspInlayHint = { fg = p.fg_gutter, italic = true },
    LspSignatureActiveParameter = { bg = p.visual, bold = true },
  }
  for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
  end

  local term = {
    p.bg_dark, p.red, p.green, p.yellow, p.blue, p.purple, p.cyan, p.fg_dark,
    p.fg_gutter, p.red, p.green, p.yellow, p.blue, p.purple, p.cyan, p.fg,
  }
  for i, c in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = c
  end
end
