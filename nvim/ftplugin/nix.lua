vim.lsp.enable("nil_ls")

require("format").attach({
  function()
    return { "nixfmt" }
  end,
})
