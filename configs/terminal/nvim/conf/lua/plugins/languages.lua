-- Rust and Lean are plugins. Go, Zig, C/C++, and Python attach from lua/config/lsp.lua.
return {
	{
		"mrcjkb/rustaceanvim",
		version = "^9",
		-- Filetype plugin. lazy's ft= load misses the first FileType rust.
		lazy = false,
		init = function()
			vim.g.rustaceanvim = {
				server = {
					cmd = { "rust-analyzer" },
					default_settings = {
						["rust-analyzer"] = {
							cargo = { allFeatures = true },
						},
					},
				},
			}
		end,
	},
	{
		"Julian/lean.nvim",
		event = { "BufReadPre *.lean", "BufNewFile *.lean" },
		dependencies = { "nvim-lua/plenary.nvim" },
		init = function()
			-- Force ELAN_HOME onto goinfre if an older shell still exports a dead path.
			local goinfre_elan = (vim.env.GOINFRE or ("/goinfre/" .. (vim.env.USER or ""))) .. "/elan"
			if vim.fn.isdirectory(goinfre_elan) == 1 then
				vim.env.ELAN_HOME = goinfre_elan
			end
			local elan = vim.env.ELAN_HOME or (vim.env.HOME .. "/.elan")
			local bin = elan .. "/bin"
			if vim.fn.executable(bin .. "/lean") == 1 then
				vim.env.PATH = bin .. ":" .. vim.env.PATH
			end
			vim.g.lean_config = { mappings = true }
			-- Support repos like open-math-agents where the Lake workspace lives
			-- under .oma/formal-conjectures/ while .lean files live in reductions/ or proofs/.
			vim.lsp.config("leanls", {
				root_dir = function(bufnr, on_dir)
					local fname = vim.fs.normalize(vim.api.nvim_buf_get_name(bufnr))
					local packages_suffix = "/.lake/packages/"
					local _, endpos = fname:find(packages_suffix)
					if endpos then
						on_dir(fname:sub(1, endpos - #packages_suffix))
						return
					end
					local lake_root = vim.fs.root(fname, { { "lakefile.toml", "lakefile.lean", "lean-toolchain" } })
					if lake_root then
						on_dir(lake_root)
						return
					end
					local git_root = vim.fs.root(fname, ".git")
					if git_root then
						local oma_lake = vim.fs.joinpath(git_root, ".oma", "formal-conjectures")
						if
							vim.uv.fs_stat(vim.fs.joinpath(oma_lake, "lakefile.toml"))
							or vim.uv.fs_stat(vim.fs.joinpath(oma_lake, "lakefile.lean"))
						then
							on_dir(oma_lake)
							return
						end
					end
					on_dir(git_root)
				end,
			})
		end,
	},
}
