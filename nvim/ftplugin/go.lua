vim.keymap.set("n", "<localleader>ie", "oif err != nil {<CR>}<Esc>Oreturn err<Esc>", { buf = 0 })
vim.keymap.set("n", "<localleader>ia", 'oassert.NoError(err, "")<Esc>F";a', { buf = 0 })
vim.keymap.set(
  "n",
  "<localleader>if",
  'oif err != nil {<CR>}<Esc>Olog.Fatalf("error: %s\\n", err.Error())<Esc>jj',
  { buf = 0 }
)
vim.keymap.set(
  "n",
  "<localleader>il",
  'oif err != nil {<CR>}<Esc>O.logger.Error("error", "error", err)<Esc>F.;i',
  { buf = 0 }
)

require("format").attach({
  function(file)
    return { "goimports", "-srcdir", vim.fs.dirname(file) }
  end,
  function()
    return { "gofmt" }
  end,
})
