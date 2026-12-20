local M = {}

-- Attribute keys nvim_get_hl can return; if none of these are set on a
-- group, it has no real visual style.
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

local no_tail_ft = {
  markdown = true,
  md = true,
}

local DELIM_HL = "@comment"

-- Diagnostic severities shown inside the " ... " delimiter, most severe first.
local severities = {
  { vim.diagnostic.severity.ERROR, "DiagnosticError", "E" },
  { vim.diagnostic.severity.WARN, "DiagnosticWarn", "W" },
  { vim.diagnostic.severity.INFO, "DiagnosticInfo", "I" },
  { vim.diagnostic.severity.HINT, "DiagnosticHint", "H" },
}

-- Cache of resolved style lookups; cleared on colorscheme change.
local style_cache = {}
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("Fish.foldtext", { clear = false }),
  callback = function()
    style_cache = {}
  end,
})

-- Does `name` (or one of its dotted fallbacks, e.g. "@a.b.c" -> "@a.b" -> "@a")
-- resolve to a highlight group with any actual visual attribute? Mirrors the
-- fallback Neovim itself does when rendering "@..." highlight names, since
-- nvim_get_hl doesn't perform that fallback for us.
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

-- LSP semantic token at (row, col): mirror Neovim's own precedence
-- (typemod > mod > type) and only accept groups that have a real style.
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

-- Resolve a highlight group for (row, col) in `buffer`, or nil when the
-- position has no style of its own.
--
-- Returning nil (instead of "Normal") matters: "Normal" carries a background,
-- which would paint over Folded / CursorLine / Visual and leave "holes" in the
-- fold line. With nil the chunk inherits whatever is underneath.
-- row/col are 0-indexed (treesitter/LSP convention).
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

-- Append `text` with `hl` to `chunks`, merging with the previous chunk when the
-- highlight is the same (fewer chunks = cheaper redraws).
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

-- Highlight one buffer line into chunks.
-- - Tabs are expanded to spaces (foldtext would otherwise render each tab as a
--   single unhighlighted cell).
-- - Leading whitespace is skipped when `skip_indent` is set.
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

-- Diagnostic counts per severity for lines [lnum_start, lnum_end] (0-indexed).
local function diagnostic_counts(buffer, lnum_start, lnum_end)
  local counts = {}
  for _, d in ipairs(vim.diagnostic.get(buffer)) do
    if d.lnum >= lnum_start and d.lnum <= lnum_end then
      counts[d.severity] = (counts[d.severity] or 0) + 1
    end
  end
  return counts
end

-- Icon for a severity: reuse the text of vim.diagnostic.config().signs when it
-- is configured, otherwise fall back to a letter.
local function severity_icon(severity, fallback)
  local signs = (vim.diagnostic.config() or {}).signs
  if type(signs) == "table" and type(signs.text) == "table" then
    local text = signs.text[severity]
    if text and text ~= "" then
      return vim.trim(text)
    end
  end
  return fallback
end

-- The " ... " delimiter; when the folded range has diagnostics it becomes
-- " ... E2 W1 ... ".
local function push_delimiter(chunks, buffer)
  local counts = diagnostic_counts(buffer, vim.v.foldstart - 1, vim.v.foldend - 1)

  local parts = {}
  for _, s in ipairs(severities) do
    local severity, hl, fallback = s[1], s[2], s[3]
    local n = counts[severity]
    if n and n > 0 then
      parts[#parts + 1] = { severity_icon(severity, fallback) .. " " .. n, hl }
    end
  end

  push(chunks, " ... ", DELIM_HL)
  if #parts == 0 then
    return
  end

  for i, part in ipairs(parts) do
    if i > 1 then
      push(chunks, " ", nil)
    end
    push(chunks, part[1], part[2])
  end
  push(chunks, " ... ", DELIM_HL)
end

M.build_fold_text = function()
  local foldmethod = vim.wo.foldmethod
  local buffer = vim.api.nvim_get_current_buf()

  -- Manual, Diff, Syntax: use Vim's default fold text.
  if foldmethod ~= "indent" and foldmethod ~= "expr" and foldmethod ~= "marker" then
    return vim.fn.foldtext()
  end

  local chunks = {}
  local first_line = vim.fn.getbufline(buffer, vim.v.foldstart)[1] or ""
  local filetype = vim.bo[buffer].filetype

  -- Indent: preserve the indentation of the fold start line.
  if foldmethod == "indent" then
    local indent = first_line:match("^%s*") or ""
    indent = indent:gsub("\t", string.rep(" ", vim.bo[buffer].tabstop))
    push(chunks, indent, nil)
    push_delimiter(chunks, buffer)
    return chunks
  end

  -- Expr / Marker: highlighted first line + delimiter + tail.
  local last_line = vim.fn.getbufline(buffer, vim.v.foldend)[1] or ""
  local ts_active = require("vim.treesitter.highlighter").active[buffer] ~= nil

  highlight_line(chunks, buffer, filetype, ts_active, vim.v.foldstart - 1, first_line, false)
  push_delimiter(chunks, buffer)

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

function M.setup()
  vim.go.foldtext = M.build_fold_text()
end

return M
