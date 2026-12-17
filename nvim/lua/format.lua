local api = vim.api
local diff = (vim.text and vim.text.diff) or vim.diff

local M = {}
local registry = {} -- buffer -> steps, used by formatexpr
-- these move code around, so applying only part of their diff could lose lines
local whole_buffer_only = { goimports = true, isort = true }

local function notify(msg)
  vim.notify("format: " .. msg, vim.log.levels.WARN)
end

local function has_lsp(buf, range)
  local method = range and "textDocument/rangeFormatting" or "textDocument/formatting"
  return #vim.lsp.get_clients({ bufnr = buf, method = method }) > 0
end

-- returns false when no attached server can do it
local function lsp_format(buf, range)
  if not has_lsp(buf, range) then
    return false
  end
  local lsp_range
  if range then
    local last = api.nvim_buf_get_lines(buf, range[2] - 1, range[2], false)[1] or ""
    lsp_range = { start = { range[1], 0 }, ["end"] = { range[2], #last } }
  end
  vim.lsp.buf.format({ bufnr = buf, async = true, range = lsp_range })
  return true
end

local function file_name(buf)
  local file = api.nvim_buf_get_name(buf)
  if file == "" then
    file = vim.fs.joinpath(vim.fn.getcwd(), "stdin." .. vim.bo[buf].filetype)
  end
  return file
end

-- the installed commands that can run for this file and range
local function resolve(steps, file, range)
  local cmds = {}
  for _, step in ipairs(steps) do
    local cmd = step(file)
    if cmd and vim.fn.executable(cmd[1]) == 1 and not (range and whole_buffer_only[vim.fs.basename(cmd[1])]) then
      cmds[#cmds + 1] = cmd
    end
  end
  return cmds
end

local function whole(buf, range)
  return range and range[1] <= 1 and range[2] >= api.nvim_buf_line_count(buf)
end

-- Replace only the changed hunks, so marks, folds and cursor stay put.
-- With a range, only the changes inside it are applied.
local function apply(buf, old, new, range)
  local hunks = diff(table.concat(old, "\n") .. "\n", table.concat(new, "\n") .. "\n", {
    result_type = "indices",
    algorithm = "histogram",
  })
  -- bottom to top, so earlier line numbers stay valid
  for i = #hunks, 1, -1 do
    local a, count_a, b, count_b = unpack(hunks[i])
    local wanted = true
    if range then
      local first, last = range[1], range[2]
      if count_a == 0 then
        wanted = a >= first and a < last
      else
        wanted = a <= last and a + count_a - 1 >= first
        -- same number of lines: cut the hunk down to the range
        if wanted and count_a == count_b then
          local skip = math.max(first - a, 0)
          local count = math.min(a + count_a - 1, last) - (a + skip) + 1
          a, b, count_a, count_b = a + skip, b + skip, count, count
        end
      end
    end
    if wanted then
      local start = count_a == 0 and a or a - 1
      api.nvim_buf_set_lines(buf, start, start + count_a, false, vim.list_slice(new, b, b + count_b - 1))
    end
  end
end

---@param steps (fun(file: string): string[]?)[] run in order, each one piped into the next
---@param range integer[]? { first_line, last_line }
function M.format(steps, buf, range)
  buf = buf or api.nvim_get_current_buf()
  if whole(buf, range) then
    range = nil
  end
  if not vim.bo[buf].modifiable then
    return notify("buffer is not modifiable")
  end

  local file = file_name(buf)
  local cmds = resolve(steps, file, range)
  if #cmds == 0 then
    if not lsp_format(buf, range) then
      notify("no formatter available")
    end
    return
  end

  local dir = vim.fs.dirname(file)
  local cwd = vim.uv.fs_stat(dir) and dir or nil
  local tick = api.nvim_buf_get_changedtick(buf)
  local old = api.nvim_buf_get_lines(buf, 0, -1, false)

  local function stale()
    return not api.nvim_buf_is_valid(buf) or api.nvim_buf_get_changedtick(buf) ~= tick
  end

  local function run(i, input)
    local cmd = cmds[i]
    vim.system(
      cmd,
      { stdin = input, cwd = cwd, text = true, timeout = 5000 },
      vim.schedule_wrap(function(res)
        if stale() then
          return -- you kept typing: never overwrite newer text
        end
        local name = vim.fs.basename(cmd[1])
        local function fail(msg)
          if not lsp_format(buf, range) then
            notify(name .. " " .. msg)
          end
        end
        if res.code ~= 0 then
          return fail("failed: " .. vim.trim(res.stderr or ""))
        end
        local out = res.stdout or ""
        if out == "" and vim.trim(input) ~= "" then
          return fail("returned nothing")
        end
        if i < #cmds then
          return run(i + 1, out)
        end
        local new = vim.split((out:gsub("\r\n", "\n"):gsub("\n$", "")), "\n", { plain = true })
        apply(buf, old, new, range)
      end)
    )
  end

  run(1, table.concat(old, "\n") .. "\n")
end

function M.formatexpr()
  -- leave automatic 'textwidth' wrapping while typing to Neovim
  if vim.fn.mode():match("^[iR]") then
    return 1
  end
  local buf = api.nvim_get_current_buf()
  local range = { vim.v.lnum, vim.v.lnum + vim.v.count - 1 }
  local partial = not whole(buf, range) and range or nil
  -- nothing can format it: let Neovim do its normal gq
  if #resolve(registry[buf], file_name(buf), partial) == 0 and not has_lsp(buf, partial) then
    return 1
  end
  M.format(registry[buf], buf, range)
  return 0
end

function M.attach(steps)
  local buf = api.nvim_get_current_buf()
  registry[buf] = steps
  vim.bo[buf].formatexpr = "v:lua.require'format'.formatexpr()"
  vim.keymap.set("n", "<leader>cf", function()
    M.format(steps, buf)
  end, { buffer = buf, desc = "Format buffer" })
end

return M
