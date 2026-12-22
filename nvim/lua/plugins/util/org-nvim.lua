return {
  {
    "https://github.com/xheisenbugx/org.nvim",
    lazy = true,
    ft = "org",
    -- event = "VeryLazy",
    opts = {
      org_directory = "~/Notes",
      agenda_files = { "~/Notes/**/*.org" },
      default_notes_file = "~/Notes/refile.org",
    },
    keys = {
      -- TODO: add desc...
      { "<leader>oc", desc = "Capture" },
      { "<leader>oa", desc = "Agenda" },
      { "<leader>oxq" },
      { "<leader>oxo" },
      { "<leader>ols", desc = "Store Link" },
      { "<leader>og" },
      { "<leader>oxj" },
      -- { "<localleader>c" },
      -- { "<localleader>l" },
      -- { "<localleader>a" },
      { "<C-c>c", desc = "Capture" },
      { "<C-c>a", desc = "Agenda" },
      { "<C-c>l", desc = "Store Link" },
    },
  },
  {
    "saghen/blink.cmp",
    optional = true,
    opts = {
      sources = {
        per_filetype = { org = { inherit_defaults = true, "org" } },
        providers = { org = { name = "Org", module = "org.completion.blink" } },
      },
    },
  },
}
