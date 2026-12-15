local map = vim.keymap.set

map("n", "<leader>w", "<cmd>wa<cr>", { desc = "Save All Files" })
map("n", "<leader>q", "<cmd>qa<cr>", { desc = "Quit All" })
map("x", "J", ":m '>+1<CR>gv=gv", { desc = "Move Down", silent = true })
map("x", "K", ":m '<-2<CR>gv=gv", { desc = "Move Up", silent = true })

map("n", "<leader>fx", "<cmd>!chmod +x %<CR>", { desc = "Make Executable", silent = true })

-- szatau current file
map("n", "<leader>fs", "<cmd>source<cr>", { desc = "Source Current Buffer" })
