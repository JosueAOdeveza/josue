-- Debugging (nvim-dap): Python via debugpy, JS/TS/React via vscode-js-debug.
-- Adapters come from Mason (see settings.tooling); keymaps live in keymaps.lua.
local js_filetypes = {
  "javascript",
  "javascriptreact",
  "typescript",
  "typescriptreact",
}

local function setup_js(dap)
  local adapter = {
    type = "server",
    host = "localhost",
    port = "${port}",
    executable = { command = "js-debug-adapter", args = { "${port}" } },
  }
  dap.adapters["pwa-node"] = adapter
  dap.adapters["pwa-chrome"] = adapter

  for _, filetype in ipairs(js_filetypes) do
    dap.configurations[filetype] = {
      {
        type = "pwa-node",
        request = "launch",
        name = "Node: launch current file",
        program = "${file}",
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**", "**/node_modules/**" },
      },
      {
        type = "pwa-node",
        request = "attach",
        name = "Node: attach to process",
        processId = require("dap.utils").pick_process,
        cwd = "${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**", "**/node_modules/**" },
      },
      {
        -- Start the dev server first (npm run dev); this opens Chrome on it.
        type = "pwa-chrome",
        request = "launch",
        name = "Chrome: launch dev server URL (React)",
        url = function()
          return vim.fn.input("URL: ", "http://localhost:5173")
        end,
        webRoot = "${workspaceFolder}",
        sourceMaps = true,
      },
    }
  end
end

return {
  {
    "mfussenegger/nvim-dap",
    lazy = true,
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "mfussenegger/nvim-dap-python",
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      vim.fn.sign_define("DapBreakpoint", {
        text = "●",
        texthl = "DiagnosticError",
      })
      vim.fn.sign_define("DapBreakpointCondition", {
        text = "◆",
        texthl = "DiagnosticWarn",
      })
      vim.fn.sign_define("DapLogPoint", {
        text = "◆",
        texthl = "DiagnosticInfo",
      })
      vim.fn.sign_define("DapStopped", {
        text = "▶",
        texthl = "DiagnosticOk",
        linehl = "Visual",
      })

      -- Panels on the right and a short bottom tray keep the code wide. On the
      -- left they sat beside nvim-tree, which absorbed their width on close.
      dapui.setup({
        layouts = {
          {
            position = "right",
            size = 40,
            elements = {
              { id = "scopes", size = 0.4 },
              { id = "watches", size = 0.2 },
              { id = "stacks", size = 0.2 },
              { id = "breakpoints", size = 0.2 },
            },
          },
          {
            position = "bottom",
            size = 8,
            elements = {
              { id = "repl", size = 0.5 },
              { id = "console", size = 0.5 },
            },
          },
        },
      })

      -- Hide the file tree while debugging and bring it back afterwards.
      local tree = require("nvim-tree.api").tree
      local tree_was_open = false
      local function open_ui()
        tree_was_open = tree.is_visible()
        if tree_was_open then
          tree.close()
        end
        dapui.open()
      end
      local function close_ui()
        dapui.close()
        if tree_was_open and not tree.is_visible() then
          tree.toggle({ focus = false })
        end
        tree_was_open = false
      end
      dap.listeners.after.event_initialized.dapui = open_ui
      dap.listeners.before.event_terminated.dapui = close_ui
      dap.listeners.before.event_exited.dapui = close_ui

      -- Mason's debugpy-adapter runs the adapter; the debugged program uses
      -- the project's interpreter (VIRTUAL_ENV, ./.venv, ./venv, or python3).
      require("dap-python").setup("debugpy-adapter")
      setup_js(dap)
    end,
  },
}
