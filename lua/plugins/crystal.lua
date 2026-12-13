-- Crystal: language server + debugging.
--
-- LSP is lattice, not crystalline: the Mason crystalline binary (v0.20.0) is
-- linked against Homebrew's llvm@22, which is not installed here (this machine
-- has llvm 23), so it dies on start with
--
--   dyld: Library not loaded: /opt/homebrew/opt/llvm@22/lib/libLLVM.dylib
--
-- lattice is the Crystal server the helix config uses, lives in ~/.local/bin and
-- works. If llvm@22 ever gets installed, drop the `handlers.crystalline = false`
-- line and use crystalline instead (or as well).
--
-- Debugging lives in lua/user/crystal_dap.lua and reuses the codelldb adapter
-- AstroNvim already sets up for rust/c/cpp.

return {
  {
    "AstroNvim/astrolsp",
    optional = true,
    opts = function(_, opts)
      local astrocore = require "astrocore"

      opts.servers = astrocore.list_insert_unique(opts.servers, { "lattice" })
      opts.handlers = vim.tbl_deep_extend("force", opts.handlers or {}, { crystalline = false })
      opts.config = vim.tbl_deep_extend("force", opts.config or {}, {
        lattice = {
          cmd = { vim.fn.exepath "lattice" ~= "" and vim.fn.exepath "lattice" or "lattice" },
          filetypes = { "crystal" },
          root_markers = { "shard.yml", "shard.lock" },
        },
      })
    end,
  },
  {
    "mfussenegger/nvim-dap",
    optional = true,
    init = function()
      -- Register the crystal configurations up front. AstroNvim's nvim-dap
      -- config only patches launch.json parsing, and the other packs only add
      -- their own filetypes, so appending here survives all of them; a
      -- VeryLazy/FileType hook turned out to be unreliable because nvim-dap is
      -- lazy and can be loaded after those events fire.
      require("user.crystal_dap").setup()
    end,
  },
}
