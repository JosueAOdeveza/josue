vim.opt.number = true
vim.opt.relativenumber = true

-- vim.opt.timeoutlen = 300
-- vim.opt.ttimeoutlen = 30

-- Enable modifying the terminal/window title
vim.opt.title = true

-- Set the title format
vim.opt.titlestring = "%f - nvim"

vim.opt.cursorline = true
-- vim.opt.colorcolumn = { 80 }

vim.opt.backupcopy = "yes" -- It fixed the bun error on --watch --hot

vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.autoindent = true
vim.opt.smartindent = true

vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"

-- Clipboard
if os.getenv("SSH_TTY") or os.getenv("SSH_CONNECTION") then
  local osc52 = require("vim.ui.clipboard.osc52")
  vim.g.clipboard = {
    name = "OSC 52",
    copy = {
      ["+"] = osc52.copy("+"),
      ["*"] = osc52.copy("*"),
    },
    paste = {
      ["+"] = function()
        return vim.split(vim.fn.getreg('"'), "\n")
      end,
      ["*"] = function()
        return vim.split(vim.fn.getreg('"'), "\n")
      end,
    },
  }
end

vim.opt.wrap = false
vim.opt.hlsearch = true
vim.opt.incsearch = true

-- Tenta manter o cursor mais ao centro no scroll
vim.opt.scrolloff = math.floor(vim.o.lines * 0.145)
vim.opt.sidescrolloff = math.floor(vim.o.columns * 0.08)

vim.opt.sessionoptions =
  "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"

-- Render tabs and white spaces
vim.opt.list = true
vim.opt.listchars = "tab:>-,trail:-,lead:·,eol:¬"

-- restaura posição do cursor
vim.cmd([[
  autocmd BufReadPost * if line("'\"") > 0 && line("'\"") <= line("$") |
    \ exe "normal! g`\"" | endif
]])

-- :q on the last editing window also stops a debug session and closes the file
-- tree and debug panels, so Neovim exits instead of leaving only those sidebars
-- (and a running program terminal) behind.
local function is_sidebar(win)
  local filetype = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
  return filetype == "NvimTree"
    or filetype == "dap-repl"
    or filetype:match("^dapui_") ~= nil
end
local function other_windows(current)
  return vim.tbl_filter(function(win)
    return win ~= current and vim.api.nvim_win_get_config(win).relative == ""
  end, vim.api.nvim_tabpage_list_wins(0))
end
vim.api.nvim_create_autocmd("QuitPre", {
  group = vim.api.nvim_create_augroup("close_sidebars_on_quit", {}),
  callback = function()
    local current = vim.api.nvim_get_current_win()
    -- Also for a modified buffer: with the sidebars gone, :q reports E37
    -- instead of hiding the unsaved buffer behind the file tree.
    if is_sidebar(current) then
      return
    end
    for _, win in ipairs(other_windows(current)) do
      if not is_sidebar(win) then
        return
      end
    end
    local dap = package.loaded.dap
    if dap and dap.session() then
      dap.terminate()
      vim.wait(3000, function()
        return dap.session() == nil
      end, 50)
    end
    -- Ending the session can reopen panels; close whatever is there now.
    for _, win in ipairs(other_windows(current)) do
      if is_sidebar(win) then
        pcall(vim.api.nvim_win_close, win, true)
      end
    end
  end,
})

-- highlight on yank
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function()
    vim.highlight.on_yank({ higroup = "IncSearch", timeout = 1000 })
  end,
})
