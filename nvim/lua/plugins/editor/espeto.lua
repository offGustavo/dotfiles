return {
  "offGustavo/espeto.nvim",
  dev = true,
  opts = {},
  keys = function()
    local k = {
      {
        "<leader>ha",
        function()
          require "espeto".add()
        end,
        desc = "Add File",
      },
      {
        "<leader>hd",
        function()
          require "espeto".remove()
        end,
        desc = "Remove Current File",
      },
      {
        "<leader>he",
        function()
          require "espeto".menu()
        end,
        desc = "Quick Menu",
      },
      {
        "<leader>hn",
        function()
          require "espeto".next()
        end,
        desc = "Next File",
      },
      {
        "<leader>hp",
        function()
          require "espeto".prev()
        end,
        desc = "Previous File",
      },
    }
    for i = 1, 9 do
      table.insert(k, {
        "<leader>" .. i,
        function()
          require "espeto".select(i)
        end,
        desc = "Go to File " .. i,
      })
    end
    return k
  end,
}
