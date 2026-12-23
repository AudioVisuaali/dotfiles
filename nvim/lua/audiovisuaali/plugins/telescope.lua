return {
	"nvim-telescope/telescope.nvim",
	branch = "0.1.x",
	dependencies = {
		"nvim-lua/plenary.nvim",
		{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		"nvim-tree/nvim-web-devicons",
	},
	keys = {
		{
			";;",
			function()
				local builtin = require("telescope.builtin")
				builtin.resume()
			end,
			desc = "Resume the previous telescope picker",
		},
		{
			";e",
			function()
				vim.notify("Running tsc --noEmit...", vim.log.levels.INFO, { title = "TypeScript" })

				local output = {}
				vim.fn.jobstart({ "npx", "tsc", "--noEmit", "--pretty", "false" }, {
					cwd = vim.fn.getcwd(),
					stdout_buffered = true,
					on_stdout = function(_, data)
						if data then
							vim.list_extend(output, data)
						end
					end,
					on_exit = function()
						local qf_items = {}
						for _, line in ipairs(output) do
							local file, lnum, col, code, msg =
								line:match("^(.-)%((%d+),(%d+)%): error (TS%d+): (.*)$")
							if file then
								table.insert(qf_items, {
									filename = file,
									lnum = tonumber(lnum),
									col = tonumber(col),
									text = code .. ": " .. msg,
								})
							end
						end

						if #qf_items == 0 then
							vim.notify("No TypeScript errors found", vim.log.levels.INFO, { title = "TypeScript" })
							return
						end

						vim.fn.setqflist({}, " ", { title = "TypeScript Errors", items = qf_items })
						require("telescope.builtin").quickfix()
					end,
				})
			end,
			desc = "Run tsc --noEmit and list errors in Telescope",
		},
		{
			"fr",
			function()
				local builtin = require("telescope.builtin")
				builtin.lsp_references()
			end,
			desc = "Lists Function names, variables, from Treesitter",
		},
		{
			";s",
			function()
				local builtin = require("telescope.builtin")
				builtin.treesitter()
			end,
			desc = "Lists Function names, variables, from Treesitter",
		},
		{
			";r",
			function()
				local builtin = require("telescope.builtin")
				builtin.live_grep({ max_results = 20 })
			end,
			desc = "Search for a string in your current working directory and get results live as you type, respects .gitignore",
		},
		{
			";R",
			function()
				local builtin = require("telescope.builtin")
				builtin.live_grep({
					max_results = 20,
					additional_args = function()
						return { "--no-ignore" }
					end,
				})
			end,
			desc = "Search for a string in your current working directory, including gitignored files (slower)",
		},
		{
			";b",
			function()
				local builtin = require("telescope.builtin")
				builtin.buffers()
			end,
			desc = "Lists open buffers",
		},
		{
			"<C-p>",
			function()
				require("telescope.builtin").find_files()
			end,
			desc = "Find File",
		},
		{
			"<C-S-p>",
			function()
				require("telescope.builtin").find_files({
					find_command = { "rg", "--files", "--hidden", "--no-ignore", "--glob", "!.git/" },
				})
			end,
			desc = "Find File, including gitignored/generated files (slower)",
		},
	},
	config = function()
		-- local builtin = require("telescope.builtin")
		local telescope = require("telescope")
		local actions = require("telescope.actions")
		local colors = require("rose-pine.palette")

		local highlights = {
			-- https://github.com/nvim-telescope/telescope.nvim/blob/39b12d84e86f5054e2ed98829b367598ae53ab41/plugin/telescope.lua#L11-L91
			-- https://github.com/rose-pine/neovim/blob/main/lua/rose-pine/palette.lua
			TelescopePromptNormal = { bg = colors.overlay },
			TelescopePromptBorder = { fg = colors.overlay, bg = colors.overlay },

			TelescopeBorder = { fg = colors.surface, bg = colors.surface },
			TelescopeResultsBorder = { default = true, link = "TelescopeBorder" },
			TelescopePreviewBorder = { default = true, link = "TelescopeBorder" },

			TelescopePromptTitle = { fg = colors.base, bg = colors.rose },
			TelescopeResultsTitle = { fg = colors.surface, bg = colors.surface },
			TelescopePreviewTitle = { fg = colors.text, bg = colors.pine },
		}
		for k, v in pairs(highlights) do
			vim.api.nvim_set_hl(0, k, v)
		end

		telescope.setup({
			pickers = {
				find_files = {
					find_command = { "rg", "--files", "--hidden", "--glob", "!.git/" },
					hidden = true,
					respect_gitignore = true,
				},
			},
			defaults = {
				vimgrep_arguments = {
					"rg",
					"--color=never",
					"--no-heading",
					"--with-filename",
					"--line-number",
					"--column",
					"--smart-case",
					"--hidden",
					"--glob",
					"!.git/*",
				},
				file_ignore_patterns = { ".next", ".git/", "node_modules/", "build", "dist" },
				hidden = true,
				respect_gitignore = true,
				sorting_strategy = "ascending",
				path_display = { "truncate" },
				border = {},
				layout_config = {
					prompt_position = "top",
					width = 0.72,
					height = 0.8,
				},
				mappings = {
					i = {
						["<C-k>"] = actions.move_selection_previous, -- move to prev result
						["<C-j>"] = actions.move_selection_next, -- move to next result
						["<esc>"] = require("telescope.actions").close,
						["<C-c>"] = require("telescope.actions").close,

						["<Shift-u>"] = actions.preview_scrolling_up,
						["<Shift-d>"] = actions.preview_scrolling_down,

						["<C-u>"] = actions.results_scrolling_up,
						["<C-d>"] = actions.results_scrolling_down,
					},
				},
			},
			extensions = {
				fzf = {
					fuzzy = false,
					override_generic_sorter = true,
					override_file_sorter = true,
					case_mode = "smart_case",
				},
			},
		})

		telescope.load_extension("fzf")
	end,
}
