return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        hls = { mason = false },
      },
    },
  },
  {
    "mrcjkb/haskell-tools.nvim",
    init = function()
      vim.g.haskell_tools = {
        tools = {
          repl = {
            auto_focus = true,
          },
        },
      }
    end,
  },
}
