-- Ruby LSP command, resolved per project. A hardcoded
-- `cmd = { "bundle", "exec", "ruby-lsp" }` (the usual snippet) only works in
-- projects whose Gemfile includes the gem; everywhere else it fails with
-- "bundler: command not found: ruby-lsp" and no Ruby LSP ever starts, while the
-- Mason-installed binary is perfectly usable. Prefer the project's own version
-- only when the bundle actually pins it.
local function ruby_lsp_cmd(dispatchers)
  local root = vim.fn.getcwd()

  local function mentions(path, needle)
    if vim.fn.filereadable(path) == 0 then return false end
    local ok, lines = pcall(vim.fn.readfile, path)
    if not ok then return false end
    for _, line in ipairs(lines) do
      if line:find(needle, 1, true) then return true end
    end
    return false
  end

  local pinned = mentions(root .. "/Gemfile", "ruby-lsp") or mentions(root .. "/Gemfile.lock", "ruby-lsp")
  local binstub = root .. "/bin/ruby-lsp"
  local fallback = vim.fn.exepath "ruby-lsp"
  if fallback == "" then fallback = "ruby-lsp" end

  local cmd
  if pinned and vim.fn.executable(binstub) == 1 then
    cmd = { binstub }
  elseif pinned then
    cmd = { "bundle", "exec", "ruby-lsp" }
  else
    cmd = { fallback }
  end

  return vim.lsp.rpc.start(cmd, dispatchers)
end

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
        -- pins ruby-lsp, Mason's binary otherwise (see `ruby_lsp_cmd` above).
        cmd = ruby_lsp_cmd,
        settings = {
          formatter = "rubocop",
        },
      },
    },
  },
}
