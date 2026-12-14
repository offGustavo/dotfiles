vim.g.cuik = {
  default_cmd = "grep -rn ",
  run_async = true,
  short_cmds = true,
}

-- Cuik
vim.keymap.set("n", { "<M-C>", "<leader>cc" }, "<Cmd>CuikCompile<Cr>", { desc = "Compile" })
vim.keymap.set("n", { "<M-CR>", "<leader>cC" }, "<Cmd>CuikCompile<Cr>", { desc = "Recompile" })
vim.keymap.set("n", "<M-g><M-k>", "<Cmd>CuikKill<CR>", { desc = "Kill Compiler" })

-- Quickfix
vim.keymap.set("n", "<M-g><M-o>", "<Cmd>cope<Cr>", { desc = "Open Quickfix" })
vim.keymap.set("n", "<M-g><M-c>", "<Cmd>cclose<Cr>", { desc = "Close Quickfix" })
vim.keymap.set("n", "<M-g><M-n>", "<Cmd>cnext<Cr>", { desc = "Go to Next Error" })
vim.keymap.set("n", "<M-g><M-p>", "<Cmd>cprev<Cr>", { desc = "Go to Previos Error" })
vim.keymap.set("n", "<M-g><M-n>", "<Cmd>cnext<Cr>", { desc = "Go to Next Error" })
vim.keymap.set("n", "<M-g><M-p>", "<Cmd>cprev<Cr>", { desc = "Go to Previos Error" })
