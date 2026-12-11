-- REF: https://cherryramatis.xyz/posts/native-fuzzy-finder-in-neovim-with-lua-and-cool-bindings/
-- Async, cached 'findfunc' (Neovim 0.11+).
local M = {}
local uv = vim.uv

M.config = {
  ttl = 30000, -- ms before a cached listing is refreshed in the background
  complete_wait = 150, -- ms to block during completion when there is no cache yet
  exec_wait = 10000, -- ms to block on `:find` when there is no cache yet
  concurrency = 32, -- directory reads in flight (Lua fallback)
  max_files = 200000, -- safety net for `:cd C:\Users\...`
  ignore = {
    [".git"] = true,
    [".hg"] = true,
    [".svn"] = true,
    [".vs"] = true,
    ["node_modules"] = true,
    ["__pycache__"] = true,
    ["$RECYCLE.BIN"] = true,
    ["System Volume Information"] = true,
  },
}

local cache = {} -- cwd -> { files, at, job }

-- No Windows `find` here: System32\find.exe searches text, it does not list files.
local commands = {
  -- { "fd", "--type", "f", "--hidden", "--exclude", ".git", "--path-separator", "/", "-0" },
  -- { "rg", "--files", "--hidden", "--glob", "!.git", "--path-separator", "/", "-0" },
  -- { "git", "ls-files", "-z", "--cached", "--others", "--exclude-standard" },
}

local function scan_lua(root, job, done)
  local queue, active, finished = { "" }, 0, false

  local function pump()
    while active < M.config.concurrency and #queue > 0 and #job.files < M.config.max_files do
      local rel = table.remove(queue)
      active = active + 1
      uv.fs_scandir(rel == "" and root or (root .. "/" .. rel), function(_, handle)
        while handle do
          local name, kind = uv.fs_scandir_next(handle)
          if not name then
            break
          end
          local path = rel == "" and name or (rel .. "/" .. name)
          -- links/junctions are not followed, which avoids loops
          if kind == "directory" then
            if not M.config.ignore[name] then
              queue[#queue + 1] = path
            end
          elseif kind == "file" and #job.files < M.config.max_files then
            job.files[#job.files + 1] = path
          end
        end
        active = active - 1
        pump()
      end)
    end

    if active == 0 and not finished then
      finished = true
      done()
    end
  end

  pump()
end

-- Try each external tool in turn (no shell involved), then the Lua scanner.
local function run(root, job, done, i)
  local spec = commands[i]
  if not spec then
    return scan_lua(root, job, done)
  end

  local exe = vim.fn.exepath(spec[1])
  if exe == "" then
    return run(root, job, done, i + 1)
  end

  local cmd = { exe, unpack(spec, 2) }
  local pending = ""
  local function on_stdout(_, data)
    if not data then
      return
    end
    pending = pending .. data
    local start = 1
    while true do
      local nul = pending:find("\0", start, true)
      if not nul then
        break
      end
      job.files[#job.files + 1] = (pending:sub(start, nul - 1):gsub("^%./", ""))
      start = nul + 1
    end
    pending = pending:sub(start)
  end

  local ok = pcall(vim.system, cmd, { cwd = root, stdout = on_stdout, stderr = false }, function(res)
    if res.code == 0 or #job.files > 0 then
      return done()
    end
    -- failed (e.g. git outside a repository): vim.fn is not allowed here
    vim.schedule(function()
      run(root, job, done, i + 1)
    end)
  end)

  if not ok then
    run(root, job, done, i + 1)
  end
end

local function refresh(root)
  local entry = cache[root] or { at = 0 }
  cache[root] = entry
  if entry.job then
    return entry
  end

  local job = { files = {} }
  entry.job = job
  run(root, job, function()
    entry.files, entry.at, entry.job = job.files, uv.now(), nil
  end, 1)
  return entry
end

local function wait(entry, ms)
  if entry.job then
    vim.wait(ms, function()
      return entry.job == nil
    end, 10)
  end
end

local function match(files, query)
  if query == "" then
    return files
  end
  return vim.fn.matchfuzzy(files, query)
end

function M.find_files(cmdarg, cmdcomplete)
  local root = assert(uv.cwd())
  local query = cmdarg
  if vim.fn.has("win32") == 1 then
    query = query:gsub("\\", "/")
  end

  -- `:find` on an already completed name needs no listing at all
  if not cmdcomplete and uv.fs_stat(query) then
    return { query }
  end

  local entry = cache[root]
  if not entry or uv.now() - entry.at > M.config.ttl then
    entry = refresh(root) -- old results stay usable while this runs
  end

  if not entry.files then
    wait(entry, cmdcomplete and M.config.complete_wait or M.config.exec_wait)
  end

  local result = match(entry.files or entry.job.files, query)

  -- `:find` missed: the file may be newer than the cache
  if not cmdcomplete and #result == 0 and entry.job then
    wait(entry, M.config.exec_wait)
    result = match(entry.files or entry.job.files, query)
  end

  return result
end

function M.setup(opts)
  M.config = vim.tbl_deep_extend("force", M.config, opts or {})
  vim.o.findfunc = "v:lua.require'find'.find_files"

  local group = vim.api.nvim_create_augroup("FindFilesCache", { clear = true })

  -- warm the cache once you type `:find `, before you ask for completion
  vim.api.nvim_create_autocmd("CmdlineChanged", {
    group = group,
    pattern = ":",
    callback = function()
      if vim.fn.getcmdline():match("^s?v?fin%a*!?%s$") then
        local root = assert(uv.cwd())
        local entry = cache[root]
        if not entry or uv.now() - entry.at > M.config.ttl then
          refresh(root)
        end
      end
    end,
  })

  -- a written file may be new: mark every listing as stale
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function()
      for _, entry in pairs(cache) do
        entry.at = -math.huge
      end
    end,
  })

  vim.api.nvim_create_user_command("FindRefresh", function()
    cache = {}
    refresh(assert(uv.cwd()))
  end, {})
end

return M
