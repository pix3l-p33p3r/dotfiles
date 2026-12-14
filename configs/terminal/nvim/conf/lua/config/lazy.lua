local data = vim.fn.stdpath("data")
local lazypath = data .. "/lazy/lazy.nvim"
local lockfile = data .. "/lazy-lock.json"
local uv = vim.uv

local function seed_lock()
	if not uv.fs_stat(lockfile) then
		vim.fn.mkdir(data, "p")
		local ok, err, code = uv.fs_copyfile(vim.fn.stdpath("config") .. "/lazy-lock.json", lockfile, "excl")
		assert(ok or code == "EEXIST", err)
	end
end

local function setup(install_missing)
	seed_lock()
	vim.opt.rtp:prepend(lazypath)
	require("lazy").setup({
		spec = { { import = "plugins" } },
		lockfile = lockfile,
		install = { missing = install_missing },
		checker = { enabled = false, notify = false },
		change_detection = { enabled = true, notify = false },
	})
end

if uv.fs_stat(lazypath .. "/lua/lazy/init.lua") then
	setup(false)
	return
end

-- A fresh machine can edit immediately, even without network access.
vim.api.nvim_create_user_command("Lazy", function(args)
	if args.args ~= "install" then
		vim.notify("Run :Lazy install to install Neovim plugins.")
		return
	end

	seed_lock()
	local pins = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n"))
	local pin = pins["lazy.nvim"]
	if not pin then
		pin = vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json"), "\n"))["lazy.nvim"]
	end
	local root = vim.fs.dirname(lazypath)
	vim.fn.mkdir(root, "p")
	local tmp = assert(uv.fs_mkdtemp(root .. "/.bootstrap-XXXXXX"))
	local output = vim.fn.system({ "git", "clone", "--filter=blob:none", "--no-checkout", "https://github.com/folke/lazy.nvim.git", tmp })
	if vim.v.shell_error == 0 then
		output = vim.fn.system({ "git", "-C", tmp, "checkout", "--detach", pin.commit })
	end
	if vim.v.shell_error ~= 0 then
		vim.fn.delete(tmp, "rf")
		error(output)
	end
	local ok, err = uv.fs_rename(tmp, lazypath)
	if not ok then
		vim.fn.delete(tmp, "rf")
		assert(uv.fs_stat(lazypath .. "/lua/lazy/init.lua"), err)
	end
	vim.api.nvim_del_user_command("Lazy")
	setup(true)
end, { nargs = "?", desc = "Install the pinned plugin manager and plugins" })
