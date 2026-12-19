--- Reopen files at the line and column where they were last edited.
--- Uses the `"` mark that shada stores on exit. Skips the jump when the
--- cursor was already placed (e.g. `nvim +140 file`), so explicit positions win.
--- @module last_position

vim.api.nvim_create_autocmd("BufReadPost", {
  group = vim.api.nvim_create_augroup("cargdev_last_position", { clear = true }),
  callback = function(args)
    local buf = args.buf
    local line_count = vim.api.nvim_buf_line_count(buf)
    local pos = vim.api.nvim_buf_get_mark(buf, '"')
    local line, col = pos[1], pos[2]

    -- Only jump if the cursor hasn't been moved yet and the saved line still exists
    if line < 1 or line > line_count then
      return
    end
    if vim.api.nvim_win_get_cursor(0)[1] ~= 1 then
      return
    end

    pcall(vim.api.nvim_win_set_cursor, 0, { line, col })
    vim.cmd("normal! zz")
  end,
})
