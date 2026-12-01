local map = require("config.functions.map")

map {
  { "n", "<localleader>x", ":!chmod +x %<Cr>", silent = true, desc = "Make File Executable", buffer = true },
  { "n", "<localleader>r", "<Cmd>!%<Cr>", silent = true, desc = "Execute File", buffer = true },
}
