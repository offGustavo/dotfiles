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
    vim.keymap.set("n", "<leader>ff", ":fin<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<M-.>", ":fin<Space>", { desc = "Find File" })
    vim.keymap.set("n", "<M-x>", ":lua<Space>", { desc = "Lua" })
    vim.keymap.set("n", "<leader>.", function()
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
