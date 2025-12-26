local M = {}
local H = {}

local default_opts = {
  mappings = {}
}

local execute_mapping = nil

M.setup = function(opts)
  opts = H.set_opts(opts, default_opts) -- TODO

  if opts.mappings.operator ~= nil then
    vim.keymap.set('v', opts.mappings.operator, M.start_visual, {
      noremap = true, desc = "Start remote replacement operation" })

    vim.keymap.set('n', opts.mappings.operator, function()
      vim.o.operatorfunc = "v:lua.remote_replace.start_op"
      return "g@"
    end, { expr = true, noremap = true, desc = "Start remote replacement operation" })
  end

  if opts.mappings.execute_visual ~= nil then
    execute_mapping = opts.mappings.execute_visual
    vim.keymap.set('v', '<CR>', M.execute,
      { noremap = true, desc = "Execute pending remote replacement operation", })
  end
end

M.execute = function()
  if vim.b.remote_replace == nil then return end

  H.feed_esc_key()
  local text = H.get_selected_text()

  if text == nil then
    vim.notify("Text cannot be multi-line", vim.log.levels.ERROR)
    return
  end

  local rr = vim.b.remote_replace

  -- replace text from position selection_start to position selection_end
  -- with the contents of the variable 'text'
  local start_line = rr.selection_start[2] - 1
  local start_col = rr.selection_start[3] - 1
  local end_line = rr.selection_end[2] - 1
  local end_col = rr.selection_end[3]

  -- Replace the text (as a single-line array)
  vim.api.nvim_buf_set_text(0, start_line, start_col, end_line, end_col, { text })

  -- Jump back to select_start
  vim.fn.setpos('.', vim.b.remote_replace.selection_start)

  vim.b.remote_replace = nil
  vim.o.hls = false -- cancel highlight
end


-- Yank from remote location and paste over current text object
M.start = function()
  vim.b.remote_replace = {
    selection_start = vim.fn.getpos("'["),
    selection_end = vim.fn.getpos("']"),
  }

  if execute_mapping ~= nil then
    vim.notify(
      "Select the text that will replace this text and press " .. tostring(execute_mapping),
      vim.log.levels.INFO)
  end
end

M.start_op = function(motion_type)
  if motion_type ~= "char" then
    vim.notify("Unsupported motion type for this operator: " .. motion_type, vim.log.levels.ERROR)
    return
  end
  M.start()
end

_G.remote_replace = { start_op = M.start_op }

M.start_visual = function()
  -- Need to escape from visual mode in order to access marks '< and '>
  H.feed_esc_key()
  -- set '[ and '] marks to '< and '>
  H.copy_mark('<', '[')
  H.copy_mark('>', ']')

  M.start()
end

---------------------------------------

--- Feed <Esc> synchronously
H.feed_esc_key = function()
  vim.api.nvim_feedkeys('\x1b', "x", false)
end

-- E.g: `opts = set_opts(opts, { some_default = false })`
H.set_opts = function(opts, defaults)
  return vim.tbl_extend("force", defaults, opts or {})
end

H.copy_mark = function(src, dest)
  local pos = vim.api.nvim_buf_get_mark(0, src)
  vim.api.nvim_buf_set_mark(0, dest, pos[1], pos[2], {})
end

--- Returns nil if selection is multi-line
H.get_selected_text = function()
  -- Get start and end positions (1-indexed)
  local start_pos = vim.fn.getpos("'<")
  local end_pos = vim.fn.getpos("'>")

  -- Adjust to 0-indexed for nvim_buf_get_text
  local start_row = start_pos[2] - 1
  local start_col = start_pos[3] - 1
  local end_row = end_pos[2] - 1
  local end_col = end_pos[3] -- End col is inclusive, so no -1

  if start_row ~= end_row then
    return nil
  end

  local row = start_row

  -- Get the text (assuming current buffer)
  local text = vim.api.nvim_buf_get_text(0, row, start_col, row, end_col, {})

  return text[1]
end

---------------------------------------

return M
