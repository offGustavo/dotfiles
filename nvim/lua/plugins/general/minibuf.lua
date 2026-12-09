return {
  dir = "~/Projects/minibuf.lua/",
  lazy = false,
  config = function()
    vim.o.cmdheight = 0
    require("minibuf").setup({
      style = "ivy",
      max_height = 5,
      ui_select = true,
    })
    vim.keymap.set("n", "<leader><space>", ":fin<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<M-.>", ":fin<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<leader>,", ":b<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<M-,>", ":b<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<leader>/", ":LiveGrep<Space>", { desc = "Find File" }) -- TODO: Better live grep...
    vim.keymap.set("n", "<leader>fo", ":browse oldfiles<Cr>", { desc = "Old Files" })
    vim.keymap.set("n", "<leader>fr", ":browse oldfiles<Cr>", { desc = "Recent" })
    vim.keymap.set("n", "<C-h>", ":help<Space>", { desc = "Help" })
    vim.keymap.set("n", "<M-x>", ":lua<Space>", { desc = "Lua" })
    vim.keymap.set("n", "<leader>.", function()
      -- TODO: W
      local buf_path = vim.api.nvim_buf_get_name(0)
      local dir = vim.fn.fnamemodify(buf_path, ":p:h")
      if dir == "" then
        dir = "."
      end
      local cmd = ":e " .. vim.fn.fnameescape(dir) .. "/"
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(cmd, true, false, true), "n", true)
    end, { desc = "Find file like Emacs" })
  end,
}
