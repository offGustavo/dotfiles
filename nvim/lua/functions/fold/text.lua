--- One virtual-text chunk of the fold line: text and optional highlight group.
--- nil highlight lets Folded / CursorLine / Visual show through.
---@alias FoldText.Chunk [string, string?]

--- Diagnostic severity shown on the fold line.
---@alias FoldText.Severity [vim.diagnostic.Severity, string, string] severity, highlight group, fallback letter

local M = {}

--- Attribute keys nvim_get_hl can return; if none of these are set on a
--- group, it has no real visual style.
---@type string[]
local style_attrs = {
  "fg",
  "bg",
  "sp",
  "bold",
  "italic",
  "underline",
  "undercurl",
  "underdouble",
  "underdotted",
  "underdashed",
  "strikethrough",
  "reverse",
  "standout",
  "nocombine",
}

--- Filetypes whose fold line shows no tail (closing marker / last line).
---@type table<string, boolean>
local no_tail_ft = {
  markdown = true,
  md = true,
}

--- Highlight group for the " ... " delimiter and the closing marker.
---@type string
local DELIM_HL = "@comment"

--- Diagnostic severities shown at the end of the fold line, most severe first.
--- Highlighted with the same groups as vim.diagnostic's virtual text.
---@type FoldText.Severity[]
local severities = {
  { vim.diagnostic.severity.ERROR, "DiagnosticVirtualTextError", "E" },
  { vim.diagnostic.severity.WARN, "DiagnosticVirtualTextWarn", "W" },
  { vim.diagnostic.severity.INFO, "DiagnosticVirtualTextInfo", "I" },
  { vim.diagnostic.severity.HINT, "DiagnosticVirtualTextHint", "H" },
}

--- Cache of resolved style lookups; cleared on colorscheme change.
--- `false` caches a miss.
---@type table<string, string|false>
local style_cache = {}
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("Fish.foldtext", { clear = false }),
  callback = function()
    style_cache = {}
  end,
})

--- Does `name` (or one of its dotted fallbacks, e.g. "@a.b.c" -> "@a.b" -> "@a")
--- resolve to a highlight group with any actual visual attribute? Mirrors the
--- fallback Neovim itself does when rendering "@..." highlight names, since
--- nvim_get_hl doesn't perform that fallback for us.
---@param name string Highlight group name
---@return string? group The first group in the fallback chain with a style, or nil
local function resolve_style(name)
  local cached = style_cache[name]
  if cached ~= nil then
    return cached or nil
  end

  local result = false
  local candidate = name
  while candidate do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = candidate, link = false })
    if ok and hl then
      for _, attr in ipairs(style_attrs) do
        if hl[attr] ~= nil then
          result = candidate
          break
        end
      end
    end
    if result then
      break
    end
    candidate = candidate:match("^(.*)%.[^.]+$")
  end

  style_cache[name] = result
  return result or nil
end

--- LSP semantic token at (row, col): mirror Neovim's own precedence
--- (typemod > mod > type) and only accept groups that have a real style.
---@param buffer integer Buffer handle
---@param filetype string Buffer filetype, used as the group suffix
---@param row integer 0-indexed line
---@param col integer 0-indexed byte column
---@return string? group Semantic token highlight group, or nil
local function semantic_hl(buffer, filetype, row, col)
  local ok, tokens = pcall(vim.lsp.semantic_tokens.get_at_pos, buffer, row, col)
  if not ok or not tokens then
    return nil
  end

  for i = #tokens, 1, -1 do
    local t = tokens[i]
    local line = t.line or t.row
    local inside = (line == nil or line == row)
      and (t.start_col == nil or t.start_col <= col)
      and (t.end_col == nil or col < t.end_col)

    if inside and t.type then
      local candidates = {}
      for mod in pairs(t.modifiers or {}) do
        table.insert(candidates, "@lsp.typemod." .. t.type .. "." .. mod .. "." .. filetype)
      end
      for mod in pairs(t.modifiers or {}) do
        table.insert(candidates, "@lsp.mod." .. mod .. "." .. filetype)
      end
      table.insert(candidates, "@lsp.type." .. t.type .. "." .. filetype)

      for _, name in ipairs(candidates) do
        local resolved = resolve_style(name)
        if resolved then
          return resolved
        end
      end
    end
  end

  return nil
end

--- Resolve a highlight group for (row, col) in `buffer`, or nil when the
--- position has no style of its own.
---
--- Returning nil (instead of "Normal") matters: "Normal" carries a background,
--- which would paint over Folded / CursorLine / Visual and leave "holes" in the
--- fold line. With nil the chunk inherits whatever is underneath.
---@param buffer integer Buffer handle
---@param filetype string Buffer filetype
---@param ts_active boolean Whether treesitter highlighting is active (else :syntax)
---@param row integer 0-indexed line (treesitter/LSP convention)
---@param col integer 0-indexed byte column
---@return string? group Highlight group at the position, or nil
local function hl_at(buffer, filetype, ts_active, row, col)
  if not ts_active then
    local id = vim.fn.synID(row + 1, col + 1, 1)
    if id ~= 0 then
      local name = vim.fn.synIDattr(vim.fn.synIDtrans(id), "name")
      if name ~= "" and name ~= "Normal" then
        return name
      end
    end
    return nil
  end

  local lsp = semantic_hl(buffer, filetype, row, col)
  if lsp then
    return lsp
  end

  local captures = vim.treesitter.get_captures_at_pos(buffer, row, col)
  for i = #captures, 1, -1 do
    local c = captures[i]
    local resolved = resolve_style("@" .. c.capture .. "." .. c.lang)
    if resolved then
      return resolved
    end
  end

  return nil
end

--- Append `text` with `hl` to `chunks`, merging with the previous chunk when the
--- highlight is the same (fewer chunks = cheaper redraws).
---@param chunks FoldText.Chunk[] Chunks to append to (modified in place)
---@param text string Text to add; empty text is ignored
---@param hl string? Highlight group, nil for none
---@return nil
local function push(chunks, text, hl)
  if text == "" then
    return
  end
  local last = chunks[#chunks]
  if last and last[2] == hl then
    last[1] = last[1] .. text
  else
    chunks[#chunks + 1] = { text, hl }
  end
end

--- Highlight one buffer line into chunks.
--- - Tabs are expanded to spaces (foldtext would otherwise render each tab as a
---   single unhighlighted cell).
--- - Leading whitespace is skipped when `skip_indent` is set.
---@param chunks FoldText.Chunk[] Chunks to append to (modified in place)
---@param buffer integer Buffer handle
---@param filetype string Buffer filetype
---@param ts_active boolean Whether treesitter highlighting is active
---@param row integer 0-indexed line of `line`
---@param line string Text of the line
---@param skip_indent boolean Drop leading whitespace
---@return nil
local function highlight_line(chunks, buffer, filetype, ts_active, row, line, skip_indent)
  local tabstop = vim.bo[buffer].tabstop
  local vcol = 0 -- display column, for tab expansion
  local byte = 0 -- 0-indexed byte column
  local in_indent = true

  for _, char in ipairs(vim.fn.split(line, "\\zs")) do
    local is_space = char == " " or char == "\t"
    if not is_space then
      in_indent = false
    end

    local text = char
    if char == "\t" then
      local width = tabstop - (vcol % tabstop)
      text = string.rep(" ", width)
    end
    vcol = vcol + vim.fn.strdisplaywidth(text)

    if not (skip_indent and in_indent) then
      -- Whitespace never needs a syntax group; give it no highlight so the
      -- underlying Folded / CursorLine / Visual shows through.
      local hl = is_space and nil or hl_at(buffer, filetype, ts_active, row, byte)
      push(chunks, text, hl)
    end
    byte = byte + #char
  end
end

--- Diagnostic counts per severity for lines [lnum_start, lnum_end].
---@param buffer integer Buffer handle
---@param lnum_start integer First line, 0-indexed
---@param lnum_end integer Last line, 0-indexed, inclusive
---@return table<vim.diagnostic.Severity, integer> counts Count per severity (absent = 0)
local function diagnostic_counts(buffer, lnum_start, lnum_end)
  local counts = {}
  for _, d in ipairs(vim.diagnostic.get(buffer)) do
    if d.lnum >= lnum_start and d.lnum <= lnum_end then
      counts[d.severity] = (counts[d.severity] or 0) + 1
    end
  end
  return counts
end

--- Label for a severity count: the user's vim.diagnostic.config().signs text
--- when configured ("󰐼 2"), otherwise a letter ("E:2").
---@param severity vim.diagnostic.Severity
---@param fallback string Letter used when no sign text is configured
---@param n integer Number of diagnostics
---@return string label
local function severity_label(severity, fallback, n)
  local signs = (vim.diagnostic.config() or {}).signs
  if type(signs) == "table" and type(signs.text) == "table" then
    local text = signs.text[severity]
    if text and vim.trim(text) ~= "" then
      return string.format(" %s %d ", vim.trim(text), n)
    end
  end
  return string.format(" %s:%d ", fallback, n)
end

--- Diagnostics of the folded range, rendered like virtual text at the end of
--- the fold line: "--- {{{ Name ... }}} E:2 W:2 I:1".
---@param chunks FoldText.Chunk[] Chunks to append to (modified in place)
---@param buffer integer Buffer handle
---@return nil
local function push_diagnostics(chunks, buffer)
  local counts = diagnostic_counts(buffer, vim.v.foldstart - 1, vim.v.foldend - 1)
  for _, s in ipairs(severities) do
    local severity, hl, fallback = s[1], s[2], s[3]
    local n = counts[severity]
    if n and n > 0 then
      push(chunks, " ", nil)
      push(chunks, severity_label(severity, fallback, n), hl)
    end
  end
end

--- Fold line without diagnostics: first line + delimiter + tail.
---@param buffer integer Buffer handle
---@param foldmethod "indent"|"expr"|"marker"
---@return FoldText.Chunk[] chunks
local function fold_chunks(buffer, foldmethod)
  local chunks = {}
  local first_line = vim.fn.getbufline(buffer, vim.v.foldstart)[1] or ""
  local filetype = vim.bo[buffer].filetype

  -- Indent: preserve the indentation of the fold start line.
  if foldmethod == "indent" then
    local indent = first_line:match("^%s*") or ""
    indent = indent:gsub("\t", string.rep(" ", vim.bo[buffer].tabstop))
    push(chunks, indent, nil)
    push(chunks, " ... ", DELIM_HL)
    return chunks
  end

  -- Expr / Marker: highlighted first line + delimiter + tail.
  local last_line = vim.fn.getbufline(buffer, vim.v.foldend)[1] or ""
  local ts_active = require("vim.treesitter.highlighter").active[buffer] ~= nil

  highlight_line(chunks, buffer, filetype, ts_active, vim.v.foldstart - 1, first_line, false)
  push(chunks, " ... ", DELIM_HL)

  if no_tail_ft[filetype] then
    return chunks
  end

  -- Marker fold whose last line holds the closing marker: show only "}}}".
  if foldmethod == "marker" then
    local close_marker = vim.split(vim.wo.foldmarker, ",", { plain = true })[2]
    if close_marker and last_line:find(close_marker, 1, true) then
      push(chunks, close_marker, DELIM_HL)
      return chunks
    end
  end

  -- Otherwise: last line, without its indentation, highlighted.
  highlight_line(chunks, buffer, filetype, ts_active, vim.v.foldend - 1, last_line, true)
  return chunks
end

--- Build the fold line for the fold at v:foldstart..v:foldend in the current
--- window. Used as 'foldtext'.
---@return FoldText.Chunk[]|string foldtext Chunks, or Vim's default text for
--- manual / diff / syntax folds
M.build_fold_text = function()
  local foldmethod = vim.wo.foldmethod

  -- Manual, Diff, Syntax: use Vim's default fold text.
  if foldmethod ~= "indent" and foldmethod ~= "expr" and foldmethod ~= "marker" then
    return vim.fn.foldtext()
  end

  local buffer = vim.api.nvim_get_current_buf()
  local chunks = fold_chunks(buffer, foldmethod)
  push_diagnostics(chunks, buffer)
  return chunks
end

--- 'foldtext' expression that renders this module's fold line.
---@type string
M.expr = "v:lua.require('functions.fold.text').build_fold_text()"

--- Neovim's default 'foldtext'. A window still holding it has no custom
--- foldtext from a plugin or ftplugin.
---@type string
local DEFAULT_FOLDTEXT = "foldtext()"

--- Use this module's foldtext in `win`, unless something else already set one.
--- Window-local only: the global value stays at the default, because plugins
--- like fugitive only set their own foldtext when `&foldtext ==# 'foldtext()'`.
---@param win integer Window handle
---@return nil
function M.attach(win)
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  -- ftplugin/bigfile.lua manages foldtext itself while the file is loading
  if vim.b[vim.api.nvim_win_get_buf(win)].bigfile then
    return
  end
  local opts = { scope = "local", win = win }
  if vim.api.nvim_get_option_value("foldtext", opts) == DEFAULT_FOLDTEXT then
    vim.api.nvim_set_option_value("foldtext", M.expr, opts)
  end
end

--- Attach to every window, now and whenever a buffer is shown or its filetype
--- is set. Deferred with vim.schedule so ftplugins and plugin FileType
--- autocmds (which may set their own foldtext) run first.
---@return nil
function M.setup()
  vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
    group = vim.api.nvim_create_augroup("Fish.foldtext.attach", { clear = true }),
    desc = "Use the custom foldtext unless a plugin set its own",
    ---@param args vim.api.keyset.create_autocmd.callback_args
    ---@return nil
    callback = function(args)
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(args.buf) then
          for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
            M.attach(win)
          end
        end
      end)
    end,
  })

  for _, win in ipairs(vim.api.nvim_list_wins()) do
    M.attach(win)
  end
end

return M
