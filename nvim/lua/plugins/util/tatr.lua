return {
  dir = "~/Projects/tatr.vim/",
  enabled = vim.fn.has("win32") ~= 1,
  lazy = true,
  cmd = { "Tatr", "TatrTodo", "TatrFind" },
}
