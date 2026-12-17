vim.schedule(function()
  vim.pack.add {
    "https://github.com/xheisenbugx/org.nvim",
  }
  require("org").setup({
    org_directory = "~/Notes",
    agenda_files = { "~/Notes/**/*.org" },
    default_notes_file = "~/Notes/refile.org",
  })
end)
