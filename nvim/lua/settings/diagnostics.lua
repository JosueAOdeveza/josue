-- Message, source and code, e.g. "Expected expression (Pyright) [code]".
local function format(diagnostic)
  local code = diagnostic.code
    or vim.tbl_get(diagnostic, "user_data", "lsp", "code")
  local message = diagnostic.message

  if diagnostic.source then
    message = string.format("%s (%s)", message, diagnostic.source)
  end
  if code ~= nil then
    message = string.format("%s [%s]", message, code)
  end

  return message
end

vim.diagnostic.config({
  -- Show why a line is wrong below the cursor line only; other lines keep just
  -- the underline and sign. `gl` still opens the float.
  virtual_lines = { current_line = true, format = format },
  virtual_text = false,
  underline = true,
  signs = true,
  severity_sort = true,
  float = {
    border = "single",
    -- The formatter includes the code, including the legacy LSP fallback.
    suffix = "",
    format = format,
    -- max_width = math.floor(vim.o.columns * 0.95),
    -- max_height = math.floor(vim.o.lines * 0.3),
  },
})
