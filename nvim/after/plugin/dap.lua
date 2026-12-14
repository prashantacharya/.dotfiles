local dap = require("dap")
local dapui = require("dapui")

-- mason.nvim prepends its bin dir to $PATH, so mason-installed adapter
-- shims (codelldb, dlv, debugpy, js-debug-adapter) are resolvable by name below.
-- Adapter binaries are only looked up when a session starts, so it doesn't
-- matter that this file is sourced before lsp.lua runs mason.setup().

-- ─── C / C++ / Zig (codelldb) ────────────────────────────────────────────────
-- Rust also uses codelldb, but rustaceanvim registers its own adapter and
-- configurations (:RustLsp debuggables / :RustLsp debug), so it's not set here.

dap.adapters.codelldb = {
  type = "server",
  port = "${port}",
  executable = {
    command = "codelldb",
    args = { "--port", "${port}" },
  },
}

local codelldb_launch = {
  name = "Launch file",
  type = "codelldb",
  request = "launch",
  program = function()
    return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
  end,
  cwd = "${workspaceFolder}",
  stopOnEntry = false,
}

dap.configurations.c = { codelldb_launch }
dap.configurations.cpp = { codelldb_launch }
dap.configurations.zig = { codelldb_launch }

-- ─── Go (delve via nvim-dap-go) ──────────────────────────────────────────────
-- Provides "Debug", "Debug test", "Attach", etc. configurations for *.go.

require("dap-go").setup()

-- ─── Python (debugpy) ────────────────────────────────────────────────────────

require("dap-python").setup(vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python")

-- ─── JavaScript / TypeScript (vscode-js-debug) ───────────────────────────────
-- Node >= 23.6 strips TS types natively, so "Launch file" works for .ts too.

for _, adapter in ipairs({ "pwa-node", "node" }) do
  dap.adapters[adapter] = {
    type = "server",
    host = "localhost",
    port = "${port}",
    executable = {
      command = "js-debug-adapter",
      args = { "${port}" },
    },
  }
end

local js_configs = {
  {
    type = "pwa-node",
    request = "launch",
    name = "Launch file",
    program = "${file}",
    cwd = "${workspaceFolder}",
    sourceMaps = true,
    skipFiles = { "<node_internals>/**", "node_modules/**" },
  },
  {
    type = "pwa-node",
    request = "attach",
    name = "Attach to process",
    processId = require("dap.utils").pick_process,
    cwd = "${workspaceFolder}",
    sourceMaps = true,
    skipFiles = { "<node_internals>/**", "node_modules/**" },
  },
}

for _, ft in ipairs({ "javascript", "typescript", "javascriptreact", "typescriptreact" }) do
  dap.configurations[ft] = js_configs
end

-- ─── UI ──────────────────────────────────────────────────────────────────────

dapui.setup()

require("nvim-dap-virtual-text").setup({
  -- Mask anything that looks like a secret and truncate long values.
  display_callback = function(variable)
    local name = string.lower(variable.name)
    local value = string.lower(variable.value)
    if name:match("secret") or name:match("api") or name:match("token")
      or value:match("secret") or value:match("api") then
      return " *****"
    end

    if #variable.value > 15 then
      return " " .. string.sub(variable.value, 1, 15) .. "... "
    end

    return " " .. variable.value
  end,
})

dap.listeners.before.attach["dapui_config"] = function()
  dapui.open()
end
dap.listeners.before.launch["dapui_config"] = function()
  dapui.open()
end
dap.listeners.before.event_terminated["dapui_config"] = function()
  dapui.close()
end
dap.listeners.before.event_exited["dapui_config"] = function()
  dapui.close()
end

-- ─── Keymaps ─────────────────────────────────────────────────────────────────

local keyset = vim.keymap.set

keyset("n", "<F5>", dap.continue, { silent = true, desc = "DAP continue / start" })
keyset("n", "<F10>", dap.step_over, { silent = true, desc = "DAP step over" })
keyset("n", "<F11>", dap.step_into, { silent = true, desc = "DAP step into" })
keyset("n", "<F12>", dap.step_out, { silent = true, desc = "DAP step out" })
keyset("n", "<leader>b", dap.toggle_breakpoint, { silent = true, desc = "DAP toggle breakpoint" })
keyset("n", "<leader>B", function()
  dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
end, { silent = true, desc = "DAP conditional breakpoint" })
keyset("n", "<leader>du", dapui.toggle, { silent = true, desc = "DAP toggle UI" })
keyset("n", "<leader>dr", dap.repl.open, { silent = true, desc = "DAP REPL" })
keyset("n", "<leader>dc", dap.run_to_cursor, { silent = true, desc = "DAP run to cursor" })
keyset("n", "<leader>dq", dap.terminate, { silent = true, desc = "DAP terminate" })
keyset("n", "<leader>dl", dap.run_last, { silent = true, desc = "DAP run last" })
keyset("n", "<leader>?", function()
  dapui.eval(nil, { enter = true })
end, { silent = true, desc = "DAP eval under cursor" })
