-- vim: 
-- set foldmethod=expr foldexpr=v\:lua.require'fold'.foldexpr(v\:lnum) :

-- fold.lua (same module as build_fold_text)
local cache = {}

local M = {}

-- Marker depth per line, recomputed only when the buffer changes
local function marker_info(buf)
  local tick = vim.b[buf].changedtick
  local c = cache[buf]
  if c and c.tick == tick then
    return c.info
  end

  local fm = vim.split(vim.wo.foldmarker, ",", { plain = true })
  local open, close = fm[1], fm[2]
  local info, depth = {}, 0

  for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if line:find(open, 1, true) then
      depth = depth + 1
      info[i] = { kind = "open", depth = depth }
    elseif depth > 0 and line:find(close, 1, true) then
      info[i] = { kind = "close", depth = depth }
      depth = depth - 1
    else
      info[i] = { kind = "text", depth = depth }
    end
  end

  cache[buf] = { tick = tick, info = info }
  return info
end

-- Inner fold level (relative, starting at 0) from treesitter, or indent as fallback
local function inner_level(buf, lnum)
  if pcall(vim.treesitter.get_parser, buf) then
    local ok, res = pcall(vim.treesitter.foldexpr, lnum)
    if ok and res ~= nil then
      return tostring(res)
    end
  end

  -- indent fallback
  if vim.fn.getline(lnum):match("^%s*$") then
    return "="
  end
  local sw = vim.fn.shiftwidth()
  return tostring(math.floor(vim.fn.indent(lnum) / (sw > 0 and sw or 1)))
end

M.foldexpr = function(lnum)
  local buf = vim.api.nvim_get_current_buf()
  local i = marker_info(buf)[lnum]
  if not i then
    return 0
  end

  -- Markers own level 0 (and any nested marker levels)
  if i.kind == "open" then
    return ">" .. i.depth
  elseif i.kind == "close" then
    return "<" .. i.depth
  end

  -- Text line: marker depth + inner level (treesitter/indent)
  local inner = inner_level(buf, lnum)
  local prefix, n = inner:match("^([<>]?)(%d+)$")
  if not n then
    return i.depth -- "=" or anything unexpected
  end
  return prefix .. (i.depth + tonumber(n))
end

return M
