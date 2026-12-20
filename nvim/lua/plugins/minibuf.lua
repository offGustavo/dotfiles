return {
  "offGustavo/minibuf.lua",
  dev = true,
  lazy = true,
  event = { "VeryLazy", "CmdlineEnter" },
  opts = {
      style = "vertico",
      max_height = 5,
      ui_select = true,
    },
  -- config = function()
  --   -- vim.o.cmdheight = 0
  --   require("minibuf").setup({
  --     style = "vertico",
  --     max_height = 5,
  --     ui_select = true,
  --   })
  --
  --   -- Find
  --   vim.keymap.set("n", "<leader>.", function()
  --     local buf_path = vim.api.nvim_buf_get_name(0)
  --     local dir = vim.fn.fnamemodify(buf_path, ":p:h")
  --     if dir == "" then
  --       dir = "."
  --     end
  --     local cmd = ":e " .. vim.fn.fnameescape(dir) .. "/"
  --     vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(cmd, true, false, true), "n", true)
  --   end, { desc = "Find File Like Emacs" })
  --   vim.keymap.set("n", { "<leader><space>", "<M-o>" }, ":fin<Space>", { desc = "Find File" })
  --   vim.keymap.set("n", { "<leader>fo", "<leader>fr" }, ":browse oldfiles<Cr>", { desc = "Old Files" })
  --   vim.keymap.set("n", "<leader>fc", ":e <C-r>=stdpath('config')<Cr>/", { desc = "Config Files" })
  --
  --   vim.keymap.set("n", { "<leader>/", "<M-s>" }, ":LiveGrep<Space>", { desc = "Find File" }) -- TODO: Better live grep...
  --
  --   vim.keymap.set("n", "<C-h>h", ":help<Space>", { desc = "Help" })
  --
  --   vim.keymap.set("n", { "<leader>,", "<M-b>" }, ":b<Space>", { desc = "Find File" })
  --
  --   vim.keymap.set("n", "<M-x>", ":lua<Space>", { desc = "Lua" })
  -- end,
}
