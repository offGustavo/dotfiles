local map, new_command = vim.keymap.set, vim.api.nvim_create_user_command

new_command("Compile", function(o)
  require("offGustavo.Compile.api").compile(o.args)
end, { nargs = "*", complete = "shellcmd" })
new_command("Recompile", function()
  require("offGustavo.Compile.api").recompile()
end, { nargs = 0 })

map("n", "<leader>cc", "<Cmd>Compile<Cr>", { desc = "Compile" })
map("n", "<leader>cC", "<Cmd>Recompile<Cr>", { desc = "Recompile" })
map("n", "<M-C>", "<Cmd>Compile<Cr>", { desc = "Compile" })
map("n", "<M-CR>", "<Cmd>Recompile<Cr>", { desc = "Recompile" })
