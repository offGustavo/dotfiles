local set, setl = vim.opt, vim.opt_local

--- {{{ Functions
--- Clean highlight for folded text
local function folded_clear_hl()
  vim.api.nvim_set_hl(0, "Folded", { bg = "NONE" })
end

--- Set foldmethod for a buffer based if the file has a treesitter parser or not
---@param file any
local function set_foldmethod(file)
  -- NOTE: If the current foldmethod is not the default(which is 'manual'), then we overwrite the option
  -- In this case when a plugin like fugitive do `set foldmethod=syntax`, it wont be overwrite by our autocmd
  if vim.wo[0].foldmethod ~= "manual" then
    return
  end

  -- pcall returns: success (boolean), parser (parser object or nil)
  local ok, parser = pcall(vim.treesitter.get_parser, file.buf)

  -- Check if pcall succeeded AND a valid parser was actually returned
  if ok and parser then
    -- Use treesitter folding
    setl.foldmethod = "expr"
    setl.foldexpr = "v:lua.vim.treesitter.foldexpr()"
  else
    -- Fallback to indent-based folding
    setl.foldmethod = "indent"
    setl.foldexpr = "" -- clear foldexpr so it doesn't leak from previous buffers
  end
end
-- }}}

set.foldlevel = 99

-- vim.o.foldmethod = "indent"
vim.api.nvim_create_autocmd("FileType", {
  desc = "Set foldmethod dinamicly, based if the file has treesitter, if not fallback to indent",
  group = vim.api.nvim_create_augroup("Fish.foldmethod"),
  callback = function(file)
    set_foldmethod(file)
  end,
})

-- set.foldtext = ""
-- Window-local, and only where no plugin set its own foldtext
require("functions.fold.text").setup()

vim.api.nvim_create_autocmd({ "ColorScheme" }, {
  desc = "Clean Highlight for folded text",
  group = vim.api.nvim_create_augroup("Fish.foldtext", { clear = false }),
  callback = folded_clear_hl,
})

folded_clear_hl()
