local max_buffers = 10
local buffer_order = {}

local function remove_from_order(bufnr)
	for i, b in ipairs(buffer_order) do
		if b == bufnr then
			table.remove(buffer_order, i)
			break
		end
	end
end

local function is_buffer_visible(bufnr)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_buf(win) == bufnr then
			return true
		end
	end
	return false
end

local function close_oldest_buffer()
	local listed = vim.tbl_filter(function(bufnr)
		return vim.api.nvim_buf_is_valid(bufnr) and vim.bo[bufnr].buflisted
	end, buffer_order)

	if #listed <= max_buffers then
		return
	end

	for _, bufnr in ipairs(listed) do
		if not vim.bo[bufnr].modified and not is_buffer_visible(bufnr) then
			vim.api.nvim_buf_delete(bufnr, {})
			return
		end
	end
end

vim.api.nvim_create_autocmd("BufEnter", {
	callback = function(args)
		if not vim.bo[args.buf].buflisted then
			return
		end

		remove_from_order(args.buf)
		table.insert(buffer_order, args.buf)
		close_oldest_buffer()
	end,
})

vim.api.nvim_create_autocmd("BufDelete", {
	callback = function(args)
		remove_from_order(args.buf)
	end,
})
