-- Resolve the ruby-lsp command for the current project.
--
-- A hardcoded `{ "bundle", "exec", "ruby-lsp" }` (the snippet most configs use)
-- only works in projects whose Gemfile includes the gem; everywhere else it
-- fails with "bundler: command not found: ruby-lsp" and the buffer silently gets
-- no server at all. So:
--
--   * project binstub `bin/ruby-lsp` exists and the bundle pins ruby-lsp
--     -> use it (keeps the project's version),
--   * the Gemfile/Gemfile.lock mention ruby-lsp -> `bundle exec ruby-lsp`,
--   * otherwise -> the `ruby-lsp` on PATH (Mason's).
--
-- Kept in its own module so cookbooks/neovim/files/health.lua can check the
-- resolved command without starting a language server.

local M = {}

local function mentions(path, needle)
  if vim.fn.filereadable(path) == 0 then return false end
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then return false end
  for _, line in ipairs(lines) do
    if line:find(needle, 1, true) then return true end
  end
  return false
end

---@param root string? project directory, defaults to the current directory
---@return string[] command to spawn
function M.command(root)
  root = root or vim.fn.getcwd()

  local pinned = mentions(root .. "/Gemfile", "ruby-lsp") or mentions(root .. "/Gemfile.lock", "ruby-lsp")
  local binstub = root .. "/bin/ruby-lsp"

  if pinned and vim.fn.executable(binstub) == 1 then
    return { binstub }
  elseif pinned then
    return { "bundle", "exec", "ruby-lsp" }
  end

  local on_path = vim.fn.exepath "ruby-lsp"
  return { on_path ~= "" and on_path or "ruby-lsp" }
end

--- `cmd` entry for vim.lsp.Config: a function must return an RPC client.
function M.rpc(dispatchers)
  return vim.lsp.rpc.start(M.command(), dispatchers)
end

return M
