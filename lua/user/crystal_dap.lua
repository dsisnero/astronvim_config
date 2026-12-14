-- Crystal debugging for nvim-dap.
--
-- The adapter is codelldb, which AstroNvim already configures here for
-- rust/c/cpp, so no extra adapter or download is needed. Two things matter for
-- Crystal:
--
--   * the binary must be built with --debug. Without it there is no line
--     information, lldb cannot resolve breakpoints, and the session starts and
--     ends immediately (this is exactly what `crystal-dap` avoids for helix).
--     The first configuration therefore builds before launching.
--   * the lldb pretty-printers from the dotfiles repo (config/lldb/
--     crystal_formatters.py, also used by helix) render Crystal Strings as text
--     instead of raw pointers.

local M = {}

local FORMATTERS = vim.fn.expand "~/.config/lldb/crystal_formatters.py"

local function init_commands()
  if vim.fn.filereadable(FORMATTERS) == 0 then return nil end
  return { "command script import " .. FORMATTERS }
end

---Target names declared in shard.yml (the `targets:` block), in order.
local function shard_targets(root)
  local names = {}
  local shard = root .. "/shard.yml"
  if vim.fn.filereadable(shard) == 0 then return names end

  local in_targets = false
  for _, line in ipairs(vim.fn.readfile(shard)) do
    if line:match "^%S" then
      in_targets = line:match "^targets:" ~= nil
    elseif in_targets then
      local name = line:match "^%s%s([%w_.-]+):%s*$"
      if name then names[#names + 1] = name end
    end
  end
  return names
end

---Build the project with debug information. Returns ok, error-output.
local function build(root)
  if vim.fn.filereadable(root .. "/shard.yml") == 0 then
    return false, "no shard.yml in " .. root .. " -- use `Launch (pick binary)` for a single file"
  end
  -- `crystal-build` (dotfiles repo) also verifies that lldb can resolve the
  -- source; fall back to a plain debug build when it is not on PATH.
  local command = vim.fn.executable "crystal-build" == 1 and "crystal-build" or "shards build --debug"
  local output = vim.fn.systemlist {
    "sh",
    "-c",
    "cd " .. vim.fn.shellescape(root) .. " && " .. command .. " 2>&1",
  }
  if vim.v.shell_error ~= 0 then return false, table.concat(output, "\n") end
  return true
end

local function default_program(root)
  for _, target in ipairs(shard_targets(root)) do
    local path = root .. "/bin/" .. target
    if vim.fn.executable(path) == 1 then return path end
  end
end

---Build the buffer's own .cr file with debug info.
---
---Shard targets are not the only way to have a program: the bubbletea examples
---are one file per binary with no targets declared (their Makefile builds
---src/*.cr into build/*), so a shard-target-only launcher cannot debug them.
---Returns the output path, or nil plus an error.
local function build_file(root)
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" or vim.fn.filereadable(file) == 0 then
    return nil, "the buffer has no file on disk"
  end
  -- follow the project's own convention: build/ when it exists (examples),
  -- bin/ otherwise
  local out_dir = (vim.fn.isdirectory(root .. "/build") == 1) and (root .. "/build") or (root .. "/bin")
  vim.fn.mkdir(out_dir, "p")
  local out = out_dir .. "/" .. vim.fn.fnamemodify(file, ":t:r")
  local result = vim.system({ "crystal", "build", "--debug", file, "-o", out }, { cwd = root, text = true }):wait()
  if result.code ~= 0 then
    return nil, (result.stderr or "") .. (result.stdout or "")
  end
  return out
end

function M.setup()
  local dap = require "dap"

  dap.configurations.crystal = {
    {
      type = "codelldb",
      request = "launch",
      name = "Launch (build this file)",
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      initCommands = init_commands(),
      program = function()
        local root = vim.fs.root(0, { "shard.yml", "shard.lock" }) or vim.fn.getcwd()
        local built, output = build_file(root)
        if not built then
          vim.notify("crystal build failed:\n" .. tostring(output), vim.log.levels.ERROR)
          return nil
        end
        return built
      end,
    },
    {
      type = "codelldb",
      request = "launch",
      name = "Launch (build with --debug)",
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      initCommands = init_commands(),
      program = function()
        local root = vim.fs.root(0, { "shard.yml", "shard.lock" }) or vim.fn.getcwd()
        local ok, output = build(root)
        if not ok then
          vim.notify("crystal build failed:\n" .. tostring(output), vim.log.levels.ERROR)
          return nil
        end
        return default_program(root) or vim.fn.input("Path to executable: ", root .. "/bin/", "file")
      end,
    },
    {
      type = "codelldb",
      request = "launch",
      name = "Launch (pick binary)",
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
      initCommands = init_commands(),
      program = function()
        return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/bin/", "file")
      end,
    },
  }
end

return M
