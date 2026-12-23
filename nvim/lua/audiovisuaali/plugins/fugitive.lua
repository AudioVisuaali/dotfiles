return {
	"tpope/vim-fugitive",
	keys = {
		{
			"<leader>gs",
			function()
				vim.cmd("vert Git")
			end,
			desc = "git fugitive",
		},
		{ "<leader>gv", ":Gvdiffsplit<CR>", desc = "git diff split" },
	},
	config = function()
		local colors = require("rose-pine.palette")

		vim.api.nvim_set_hl(0, "FugitiveDiffAdd", { fg = colors.leaf })
		vim.api.nvim_set_hl(0, "FugitiveDiffDelete", { fg = colors.love })

		-- rose-pine links diffAdded/diffRemoved to DiffAdd/DiffDelete, which are
		-- subtle background-only tints meant for :diffthis splits. Fugitive's
		-- unified-diff syntax uses the same groups for +/- line text, so give
		-- them real foreground colors instead.
		local function set_diff_text_colors()
			vim.api.nvim_set_hl(0, "diffAdded", { fg = colors.leaf })
			vim.api.nvim_set_hl(0, "diffRemoved", { fg = colors.love })
		end

		set_diff_text_colors()
		vim.api.nvim_create_autocmd("ColorScheme", { callback = set_diff_text_colors })

		local function git_diffstat()
			local out = vim.fn.systemlist("git diff --shortstat HEAD")[1]
			if not out or out == "" then
				return "no changes"
			end

			local insertions = out:match("(%d+) insertion")
			local deletions = out:match("(%d+) deletion")

			return string.format(
				"%%#FugitiveDiffAdd#+%s%%* %%#FugitiveDiffDelete#-%s%%*",
				insertions or "0",
				deletions or "0"
			)
		end

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "fugitive",
			callback = function()
				vim.wo.winbar = git_diffstat()
			end,
		})

		-- `=` has no native diff to toggle for untracked files (git has nothing
		-- to compare against), so fall back to previewing the raw file as an
		-- "all added" pseudo-diff instead of doing nothing.
		local untracked_expanded = {}

		local function is_section_header(text)
			return text:match("^%a[%a ]*%(%d+%)$") ~= nil
		end

		local function is_untracked_line(lnum)
			local line = vim.fn.getline(lnum)
			if line == "" or is_section_header(line) then
				return false
			end
			for l = lnum - 1, 1, -1 do
				local text = vim.fn.getline(l)
				if text == "" then
					return false
				end
				if is_section_header(text) then
					return text:match("^Untracked") ~= nil
				end
			end
			return false
		end

		local function line_filename(lnum)
			return vim.fn.getline(lnum):match("^.%s+(.*)$")
		end

		local function toggle_untracked_preview(bufnr, lnum, filename)
			local key = bufnr .. ":" .. filename
			local state = untracked_expanded[key]

			vim.bo[bufnr].modifiable = true
			vim.bo[bufnr].readonly = false

			if state then
				vim.api.nvim_buf_set_lines(bufnr, state.start, state.start + state.count, false, {})
				untracked_expanded[key] = nil
			else
				local ok, content = pcall(vim.fn.readfile, filename)
				if ok then
					local diff_lines = { "@@ -0,0 +1," .. #content .. " @@" }
					for _, line in ipairs(content) do
						table.insert(diff_lines, "+" .. line)
					end
					vim.api.nvim_buf_set_lines(bufnr, lnum, lnum, false, diff_lines)
					untracked_expanded[key] = { start = lnum, count = #diff_lines }
				end
			end

			vim.bo[bufnr].modifiable = false
			vim.bo[bufnr].readonly = true
			vim.bo[bufnr].modified = false
		end

		local set_eq_mapping

		set_eq_mapping = function(bufnr, orig_eq)
			vim.keymap.set("n", "=", function()
				local lnum = vim.fn.line(".")
				local filename = line_filename(lnum)

				if is_untracked_line(lnum) and filename and filename ~= "" and vim.fn.filereadable(filename) == 1 then
					toggle_untracked_preview(bufnr, lnum, filename)
					return
				end

				if orig_eq.buffer then
					vim.fn.mapset("n", false, orig_eq)
					vim.api.nvim_feedkeys("=", "x", false)
					set_eq_mapping(bufnr, orig_eq)
				end
			end, { buffer = bufnr, silent = true })
		end

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "fugitive",
			callback = function(args)
				set_eq_mapping(args.buf, vim.fn.maparg("=", "n", false, true))
			end,
		})

		-- Shorten noisy "@@ -a,b +c,d @@ context" hunk headers down to "@c" via
		-- an overlay, keeping the real diff text intact underneath (needed for
		-- hunk staging) while only changing what's displayed.
		local hunk_ns = vim.api.nvim_create_namespace("fugitive_hunk_conceal")
		vim.api.nvim_set_hl(0, "FugitiveHunkHeader", { fg = colors.subtle })
		vim.api.nvim_set_hl(0, "FugitiveHunkHeaderBadge", { fg = colors.rose })

		local function conceal_hunk_headers(bufnr)
			vim.api.nvim_buf_clear_namespace(bufnr, hunk_ns, 0, -1)
			local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
			for i, line in ipairs(lines) do
				local newline = line:match("^@@ %-%d+,?%d* %+(%d+)")
				if newline then
					local label = " @" .. newline .. " "
					local filler = string.rep(" ", math.max(vim.fn.strdisplaywidth(line) - vim.fn.strdisplaywidth(label), 0))
					vim.api.nvim_buf_set_extmark(bufnr, hunk_ns, i - 1, 0, {
						virt_text = {
							{ label, "FugitiveHunkHeaderBadge" },
							{ filler, "FugitiveHunkHeader" },
						},
						virt_text_pos = "overlay",
						hl_mode = "combine",
					})
				end
			end
		end

		vim.api.nvim_create_autocmd("FileType", {
			pattern = "fugitive",
			callback = function(args)
				local bufnr = args.buf
				conceal_hunk_headers(bufnr)
				vim.api.nvim_buf_attach(bufnr, false, {
					on_lines = function()
						vim.schedule(function()
							if vim.api.nvim_buf_is_valid(bufnr) then
								conceal_hunk_headers(bufnr)
							end
						end)
					end,
				})
			end,
		})
	end,
}
