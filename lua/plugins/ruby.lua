return {
  {
    "williamboman/mason-lspconfig.nvim",
    optional = true,
    opts = function(_, opts)
      -- This list takes *lspconfig server* names: mason-lspconfig maps them to
      -- Mason packages itself (ruby_lsp -> ruby-lsp). Keep the underscore here.
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "ruby_lsp" }) -- Remove solargraph
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      -- This one takes *Mason package* names (:Mason), not lspconfig server
      -- names: `ruby_lsp` made MasonToolsUpdate/MasonToolsInstall abort with
      -- `Cannot find package "ruby_lsp"`, so the package name `ruby-lsp` goes
      -- here while the block above keeps the server name.
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "ruby-lsp", "rubocop" })
    end,
  },
  {
    "mfussenegger/nvim-dap",
    optional = true,
    dependencies = { "suketa/nvim-dap-ruby", config = true },
  },
  {
    "AstroNvim/astrolsp",
    optional = true,
    ---@type AstroLSPOpts
    opts = {
      --@diagnostic disable: missing-fields
      formatting = {
        format_on_save = {
          enabled = true,
        },
      },
      features = {
        inlay_hints = true,
      },

      operations = { -- enable all of the file operations
        willCreate = true,
        didCreate = true,
        willRename = true,
        didRename = true,
        willDelete = true,
        didDelete = true,
      },
    },
    -- Configure LSP server settings
    config = {
      ruby_lsp = {
        -- resolved per project: project binstub / bundle exec when the Gemfile
        -- pins ruby-lsp, the ruby-lsp on PATH otherwise (lua/user/ruby_lsp.lua).
        cmd = require("user.ruby_lsp").rpc,
        settings = {
          formatter = "rubocop",
        },
      },
    },
  },
}
