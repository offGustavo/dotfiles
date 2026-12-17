local map = require("functions.map")

map {
  { "n", "<localleader>x", ":!chmod +x %<Cr>", silent = true, desc = "Make File Executable", buffer = true },
  { "n", "<localleader>r", "<Cmd>!%<Cr>", silent = true, desc = "Execute File", buffer = true },
}

require("format").attach({
  function(file)
    return { "shfmt", "-i", "2", "-filename", file }
  end,
})
