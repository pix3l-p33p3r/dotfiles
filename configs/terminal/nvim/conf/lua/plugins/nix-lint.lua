return {
	"mfussenegger/nvim-lint",
	event = { "BufReadPre", "BufNewFile" },
	config = function()
		local lint = require("lint")
		lint.linters_by_ft = vim.tbl_extend("force", lint.linters_by_ft or {}, {
			nix = { "statix", "deadnix" },
		})

		vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave" }, {
			group = vim.api.nvim_create_augroup("UserNixLint", { clear = true }),
			pattern = "*.nix",
			callback = function()
				if vim.fn.executable("statix") == 1 or vim.fn.executable("deadnix") == 1 then
					lint.try_lint()
				end
			end,
		})
	end,
}
