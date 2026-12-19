local max_size = 1.5 * 1024 * 1024 -- bytes
local max_line_length = 1000       -- average, catches minified files

local function detect_bigfile(path, buf)
  if not path or not buf or vim.bo[buf].filetype == "bigfile" then
    return -- also lets ftplugin/bigfile.lua ask for the real filetype
  end
  local name = vim.api.nvim_buf_get_name(buf)
  if vim.fs.normalize(path) ~= vim.fs.normalize(name) then
    return
  end
  local bytes = vim.fn.getfsize(name)
  if bytes <= 0 then
    return
  end
  local lines = vim.api.nvim_buf_line_count(buf)
  if bytes > max_size or (bytes - lines) / lines > max_line_length then
    return "bigfile"
  end
end

vim.filetype.add({
  extension = {
    kbd = "kbd",
    tl = "teal",
    log = "log",
    --el = "elisp",
  },
  pattern = {
    -- bigfile filetype
    [".*"] = { detect_bigfile, { priority = math.huge } },
  },
})
