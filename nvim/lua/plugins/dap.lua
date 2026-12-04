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
              { id = "scopes", size = 0.6 },
              { id = "stacks", size = 0.4 },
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
      -- Show the end of the program output: the error line of a traceback is
      -- last, and the window otherwise stays at the top.
      local function scroll_console()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
          local buf = vim.api.nvim_win_get_buf(win)
          if vim.bo[buf].filetype == "dapui_console" then
            vim.api.nvim_win_set_cursor(win, {
              vim.api.nvim_buf_line_count(buf),
              0,
            })
          end
        end
      end
      -- Output can arrive after the session ends; scroll again once the
      -- program's terminal closes.
      vim.api.nvim_create_autocmd("TermClose", {
        group = vim.api.nvim_create_augroup("dap_console_scroll", {}),
        callback = function()
          vim.schedule(scroll_console)
        end,
      })

      -- Keep the bottom tray (program output, REPL) open after the session so
      -- print output and tracebacks stay readable; <leader>du closes it.
      local function close_ui()
        -- Close the tray too before reopening the tree: the tree's split would
        -- squeeze the output terminal to one column and lose its text.
        dapui.close()
        if tree_was_open and not tree.is_visible() then
          tree.toggle({ focus = false })
        end
        tree_was_open = false
        dapui.open({ layout = 2, reset = true })
        scroll_console()
      end
      dap.listeners.after.event_initialized.dapui = open_ui
      dap.listeners.before.event_terminated.dapui = close_ui
      dap.listeners.before.event_exited.dapui = close_ui

      -- Diagnostics hide virtual text, so nvim-dap's exception diagnostic is
      -- easy to miss: also print the error and traceback in the REPL.
      dap.listeners.after.event_stopped.exception_info = function(session, body)
        if body.reason ~= "exception" then
          return
        end
        session:request(
          "exceptionInfo",
          { threadId = body.threadId },
          function(err, info)
            if err or not info then
              return
            end
            local message = info.description or info.exceptionId
            local trace = info.details and info.details.stackTrace
            require("dap.repl").append(
              "Exception: " .. message .. (trace and ("\n" .. trace) or "")
            )
            vim.notify(message, vim.log.levels.ERROR, { title = "Debug" })
          end
        )
      end

      -- Mason's debugpy-adapter runs the adapter; the debugged program uses
      -- the project's interpreter (VIRTUAL_ENV, ./.venv, ./venv, or python3).
      require("dap-python").setup("debugpy-adapter")
      setup_js(dap)
    end,
  },
}
