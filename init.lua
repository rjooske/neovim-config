local is_macos = vim.uv.os_uname().sysname == "Darwin"

if is_macos then
  vim.opt.runtimepath:prepend("/Users/rjooske/code/not_mine/cmp-nvim-lsp")
end

local my_augroup = vim.api.nvim_create_augroup("MyAugroup", { clear = true })

-- Must exist before vim.pack.add so it fires for first-time installs.
vim.api.nvim_create_autocmd("PackChanged", {
  group = my_augroup,
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == "telescope-fzf-native.nvim" and kind ~= "delete" then
      local ok, result = pcall(function()
        return vim.system({ "make" }, { cwd = ev.data.path }):wait()
      end)
      if not ok or result.code ~= 0 then
        vim.notify(
          "Failed to build "
            .. name
            .. ":\n"
            .. (ok and result.stderr or result),
          vim.log.levels.ERROR
        )
      end
    elseif name == "nvim-treesitter" and kind == "update" then
      if not ev.data.active then
        vim.cmd.packadd("nvim-treesitter")
      end
      vim.cmd("TSUpdate")
    end
  end,
})

vim.pack.add({
  -- Common dependencies
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",

  -- Language servers
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/nvimtools/none-ls.nvim",
  "https://github.com/nvimtools/none-ls-extras.nvim",

  -- TypeScript
  "https://github.com/marilari88/twoslash-queries.nvim",

  -- Completion
  "https://github.com/hrsh7th/cmp-nvim-lsp",
  "https://github.com/hrsh7th/cmp-buffer",
  "https://github.com/hrsh7th/cmp-path",
  "https://github.com/hrsh7th/cmp-cmdline",
  "https://github.com/hrsh7th/nvim-cmp",
  "https://github.com/dcampos/nvim-snippy",
  "https://github.com/dcampos/cmp-snippy",
  "https://github.com/onsails/lspkind.nvim",

  -- Editing
  "https://github.com/numToStr/Comment.nvim",
  "https://github.com/kylechui/nvim-surround",
  "https://github.com/Wansmer/treesj",

  -- Telescope
  "https://github.com/nvim-telescope/telescope.nvim",
  "https://github.com/nvim-telescope/telescope-fzf-native.nvim",

  -- Git
  "https://github.com/tpope/vim-fugitive",
  "https://github.com/lewis6991/gitsigns.nvim",

  -- Colorscheme
  "https://github.com/ellisonleao/gruvbox.nvim",

  -- Bling
  "https://github.com/nvim-treesitter/nvim-treesitter",
  "https://github.com/SmiteshP/nvim-navic",
  "https://github.com/stevearc/dressing.nvim",
  "https://github.com/nvim-lualine/lualine.nvim",

  -- Misc
  "https://github.com/famiu/bufdelete.nvim",
  "https://github.com/dstein64/vim-startuptime",
  "https://github.com/willothy/flatten.nvim",
})

-- Early, so a nested nvim hands off its files before loading the rest.
require("flatten").setup({})

vim.g.mapleader = " "

vim.o.background = "dark"
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes"
vim.o.cursorline = true
vim.o.colorcolumn = "80"
vim.o.list = true
vim.o.pumheight = 10
vim.o.showmode = false
vim.o.laststatus = 3
vim.o.winbar = "%{%v:lua.require'nvim-navic'.get_location()%}"

vim.o.splitbelow = true
vim.o.splitright = true
vim.opt.diffopt:append("vertical")

vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.opt.formatoptions:append("mB")

vim.o.mousescroll = "ver:1,hor:1"
vim.env.LESS = "-FR --mouse --wheel-lines=1"
vim.o.backupcopy = "yes"

vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3

local max_filesize_mb = 1
local max_filesize_b = max_filesize_mb * 1000 * 1000

vim.filetype.add({ extension = { service = "systemd", timer = "systemd" } })

require("gruvbox").setup({
  overrides = {
    LspReferenceText = { standout = true },
    LspReferenceRead = { standout = true },
    LspReferenceWrite = { standout = true, underline = true },
  },
})
vim.cmd.colorscheme("gruvbox")

if is_macos then
  require("nvim-treesitter").install({ "stable", "unstable" })
end
vim.api.nvim_create_autocmd("FileType", {
  group = my_augroup,
  callback = function(args)
    local ft = vim.api.nvim_get_option_value("filetype", { buf = args.buf })
    local lang = vim.treesitter.language.get_lang(ft)
    if not (lang ~= nil and vim.treesitter.language.add(lang)) then
      return
    end
    local ok, stat = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(args.buf))
    if ok and stat ~= nil and stat.size > max_filesize_b then
      return
    end
    vim.treesitter.start(args.buf, lang)
  end,
})
vim.treesitter.language.register("bash", "sh")

vim.diagnostic.config({
  signs = false,
  severity_sort = true,
  float = {
    source = true,
    scope = "line",
  },
  virtual_text = true,
})

vim.lsp.config("clangd", {
  cmd = {
    "clangd",
    "--clang-tidy",
    "--background-index",
    "--offset-encoding=utf-8",
    -- This is a whitelist of binaries clangd is allowed to run to find where
    -- the system header files are (e.g. stdio.h, vector.h).
    -- /opt/homebrew/bin/arm-none-eabi-gcc: Used for raspberry pi pico
    -- development on macOS.
    "--query-driver=/opt/homebrew/bin/arm-none-eabi-gcc",
  },
})
vim.lsp.config("ts_ls", {
  settings = {
    -- https://github.com/typescript-language-server/typescript-language-server/blob/b224b878652438bcdd639137a6b1d1a6630129e4/docs/configuration.md?plain=1#L187
    completions = { completeFunctionCalls = true },
  },
  on_attach = function(client, bufnr)
    local twoslash_queries = require("twoslash-queries")
    twoslash_queries.setup({ multi_line = true, is_enabled = true })
    twoslash_queries.attach(client, bufnr)
  end,
})
local metals_markers = vim.deepcopy(vim.lsp.config.metals.root_markers or {})
table.insert(metals_markers, 1, "build.mill")
vim.lsp.config("metals", { root_markers = metals_markers })
vim.lsp.config("rust_analyzer", {
  settings = { ["rust-analyzer"] = { check = { command = "clippy" } } },
})
vim.lsp.enable({
  "lua_ls",
  "clangd",
  "pyright",
  "ts_ls",
  "hls",
  "gopls",
  "jdtls",
  "html",
  -- Disabled temporarily, keeps crashing the svelte language server
  -- "emmet_language_server",
  "cssls",
  "jsonls",
  "svelte",
  "ocamllsp",
  "rust_analyzer",
  "texlab",
  "tombi",
  "kotlin_language_server",
  "metals",
  "tinymist",
  "ansiblels",
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = my_augroup,
  callback = function(args)
    for _, v in ipairs(require("keymap").lsp_keymaps) do
      vim.keymap.set(
        v.mode,
        v.lhs,
        v.rhs,
        { silent = true, desc = v.desc, expr = v.expr, buf = args.buf }
      )
    end

    -- Make `gq` work by removing `formatexpr` that gets added automatically
    vim.bo[args.buf].formatexpr = nil

    local client = vim.lsp.get_client_by_id(args.data.client_id)
    assert(client ~= nil, "Failed to get LSP client")

    if client.server_capabilities.documentSymbolProvider then
      require("nvim-navic").attach(client, args.buf)
    end

    -- Disable semantic tokens
    client.server_capabilities.semanticTokensProvider = nil
  end,
})

vim.lsp.commands["rust-analyzer.triggerParameterHints"] = function()
  -- vim.lsp.buf.signature_help()
end

-- jdtls doesn't resync its Gradle classpath on restart, so dependency changes
-- stay invisible to it until this is run.
vim.api.nvim_create_user_command("JdtUpdateConfig", function()
  local clients = vim.lsp.get_clients({ name = "jdtls" })
  if #clients == 0 then
    vim.notify("jdtls is not running", vim.log.levels.WARN)
    return
  end
  for _, client in ipairs(clients) do
    -- jdtls extension, so not among the method names Neovim's types allow.
    ---@diagnostic disable-next-line: param-type-mismatch
    client:notify("java/projectConfigurationUpdate", {
      uri = vim.uri.from_fname(client.root_dir),
    })
  end
end, {})

local eslint_condition = function(utils)
  return utils.root_has_file({
    -- https://eslint.org/docs/latest/use/configure/configuration-files#configuration-file
    "eslint.config.js",
    "eslint.config.mjs",
    "eslint.config.cjs",
    "eslint.config.ts",
    "eslint.config.mts",
    "eslint.config.cts",
    -- https://eslint.org/docs/latest/use/configure/configuration-files-deprecated
    ".eslintrc.js",
    ".eslintrc.cjs",
    ".eslintrc.yaml",
    ".eslintrc.yml",
    ".eslintrc.json",
  }) and vim.fs.basename(vim.uv.cwd())
end

-- none-ls reports an error every time it runs a tool that isn't installed.
---@param sources any[]
---@return any[]
local function installed(sources)
  return vim.tbl_filter(function(source)
    local command = source._opts.command
    return type(command) ~= "string" or vim.fn.executable(command) == 1
  end, sources)
end

local null_ls = require("null-ls")
null_ls.setup({
  sources = installed({
    null_ls.builtins.formatting.stylua,
    null_ls.builtins.diagnostics.selene.with({
      condition = function(utils)
        return utils.root_has_file({ "selene.toml" })
      end,
    }),

    null_ls.builtins.formatting.clang_format.with({
      extra_filetypes = { "arduino", "glsl" },
    }),

    require("none-ls.diagnostics.eslint_d").with({
      extra_filetypes = { "svelte" },
      condition = eslint_condition,
      method = null_ls.methods.DIAGNOSTICS_ON_SAVE,
    }),
    require("none-ls.code_actions.eslint_d").with({
      extra_filetypes = { "svelte" },
      condition = eslint_condition,
    }),

    null_ls.builtins.formatting.prettierd.with({
      extra_filetypes = { "svelte", "htmldjango" },
    }),

    require("none-ls.diagnostics.flake8").with({
      extra_args = { "--extend-ignore", "E203,E741" },
    }),
    null_ls.builtins.formatting.black.with({
      extra_args = { "--line-length", "79" },
    }),
    null_ls.builtins.formatting.isort,

    null_ls.builtins.formatting.goimports,

    null_ls.builtins.formatting.ocamlformat,

    null_ls.builtins.formatting.ktlint,

    null_ls.builtins.formatting.scalafmt,

    null_ls.builtins.formatting.typstyle,

    null_ls.builtins.diagnostics.ansiblelint,
  }),
})

---@param bufnr integer Must be an explicit number and not 0.
local function format(bufnr)
  if #vim.lsp.get_clients({ bufnr = bufnr }) == 0 then
    return
  end
  local formatter = vim.bo[bufnr].filetype == "rust" and "rust_analyzer"
    or "null-ls"
  vim.lsp.buf.format({
    bufnr = bufnr,
    timeout_ms = 5000,
    filter = function(client)
      return client.name == formatter
    end,
  })
end

vim.api.nvim_create_user_command("Format", function()
  format(vim.api.nvim_get_current_buf())
end, {})

vim.api.nvim_create_autocmd("BufWritePre", {
  group = my_augroup,
  callback = function(args)
    format(args.buf)
  end,
})

require("completion").setup()

local actions = require("telescope.actions")
local telescope = require("telescope")
telescope.setup({
  defaults = {
    file_ignore_patterns = { "^.git/" },
    mappings = {
      i = {
        ["<Esc>"] = actions.close,
        ["<C-q>"] = actions.send_to_qflist,
        ["<M-q>"] = actions.send_selected_to_qflist,
      },
    },
    path_display = { "truncate" },
    preview = { filesize_limit = max_filesize_mb },
  },
  pickers = {
    find_files = { follow = true, hidden = true },
    live_grep = {
      mappings = {
        i = { ["<C-Space>"] = actions.to_fuzzy_refine },
      },
    },
    buffers = { mappings = { i = { ["<C-h>"] = actions.delete_buffer } } },
  },
  extensions = {
    fzf = {
      fuzzy = true, -- false will only do exact matching
      override_generic_sorter = true, -- override the generic sorter
      override_file_sorter = true, -- override the file sorter
      case_mode = "smart_case", -- or "ignore_case" or "respect_case"
      -- the default case_mode is "smart_case"
    },
  },
})
local fzf_ok, fzf_err = pcall(telescope.load_extension, "fzf")
if not fzf_ok then
  vim.notify(fzf_err, vim.log.levels.WARN)
end

require("gitsigns").setup({ update_debounce = 1000 })

require("Comment").setup({
  toggler = {
    line = "<Leader>/",
    block = "<Leader>?",
  },
  opleader = {
    line = "<Leader>/",
    block = "<Leader>?",
  },
})

require("nvim-surround").setup({})

local treesj = require("treesj")
treesj.setup({ use_default_keymaps = false, max_join_length = math.huge })

require("dressing").setup({
  input = { insert_only = false, win_options = { winblend = 0 } },
})

local palette = require("gruvbox").palette
local function lualine_mode(bg)
  return {
    a = { bg = bg, fg = palette.dark0, gui = "bold" },
    b = { bg = palette.dark2, fg = palette.light1 },
    c = { bg = palette.dark1, fg = palette.light4 },
  }
end

require("lualine").setup({
  sections = {
    lualine_c = { { "filename", path = 1 } },
  },
  options = {
    component_separators = { left = "", right = "" },
    section_separators = { left = "", right = "" },
    theme = {
      normal = lualine_mode(palette.light4),
      insert = lualine_mode(palette.bright_blue),
      visual = lualine_mode(palette.bright_orange),
      replace = lualine_mode(palette.bright_red),
      command = lualine_mode(palette.bright_purple),
      terminal = lualine_mode(palette.bright_green),
    },
  },
})

---@param tab_size integer
local function indent_listchars(tab_size)
  return {
    tab = "│ ",
    trail = "-",
    nbsp = "~",
    leadmultispace = "│" .. string.rep(" ", tab_size - 1),
  }
end

vim.api.nvim_create_autocmd("BufWinEnter", {
  group = my_augroup,
  callback = function(event)
    local buftype =
      vim.api.nvim_get_option_value("buftype", { buf = event.buf })
    if buftype ~= "" then
      return
    end
    local opts = require("indent").detect(
      event.buf,
      { tab_width = 4, space_widths = { 2, 4 } }
    )
    if opts == nil then
      return
    end
    for k, v in pairs(opts) do
      vim.bo[event.buf][k] = v
    end
    vim.opt_local.listchars = indent_listchars(opts.tabstop)
  end,
})

for _, v in ipairs(require("keymap").keymaps) do
  local opts = { silent = true, desc = v.desc, expr = v.expr }
  vim.keymap.set(v.mode, v.lhs, v.rhs, opts)
end

vim.keymap.set("n", "<Leader>d", function()
  local buftype = vim.api.nvim_get_option_value("buftype", { buf = 0 })
  local filetype = vim.api.nvim_get_option_value("filetype", { buf = 0 })
  local force = buftype == "terminal" or filetype == "netrw"
  require("bufdelete").bufdelete(0, force)
end)

vim.keymap.set("n", "<CR>", function()
  if vim.api.nvim_get_option_value("buftype", { buf = 0 }) == "" then
    return "van"
  else
    return "<CR>"
  end
end, { expr = true, remap = true })
vim.keymap.set("x", "<CR>", "an", { remap = true })
vim.keymap.set("x", "<S-CR>", "in", { remap = true })

---@param s string
local function print_error(s)
  vim.api.nvim_echo({ { s } }, true, { err = true })
end

---@return string | nil
local function get_current_file_relative_path()
  if vim.api.nvim_get_option_value("buftype", { scope = "local" }) == "" then
    return vim.fn.expand("%:~:.")
  end
end

vim.api.nvim_create_user_command("YankPathAbsolute", function()
  vim.fn.setreg("+", vim.fn.expand("%:p"), "c")
end, { desc = "Yank the absolute path to the current file" })

vim.api.nvim_create_user_command("YankPathRelative", function()
  local path = get_current_file_relative_path()
  if path == nil then
    print_error("The current buffer is not a file")
    return
  end
  vim.fn.setreg("+", get_current_file_relative_path(), "c")
end, { desc = "Yank the relative path from the cwd to the current file" })

vim.api.nvim_create_user_command("Rename", function(event)
  local old_path = get_current_file_relative_path()
  if old_path == nil then
    print_error("The current buffer is not a file")
    return
  end
  local new_name = event.fargs[1]
  local new_path = vim.fs.joinpath(vim.fs.dirname(old_path), new_name)
  if vim.uv.fs_stat(new_path) ~= nil then
    print_error('File "' .. new_path .. '" already exists')
    return
  end

  local old_path_abs = vim.fn.fnamemodify(old_path, ":p")
  local new_path_abs = vim.fn.fnamemodify(new_path, ":p")
  local old_uri = vim.uri.from_fname(old_path_abs)
  local new_uri = vim.uri.from_fname(new_path_abs)

  local clients = vim.lsp.get_clients({ bufnr = 0 })
  for _, client in ipairs(clients) do
    if client:supports_method("workspace/willRenameFiles") then
      local resp = client:request_sync("workspace/willRenameFiles", {
        files = { { oldUri = old_uri, newUri = new_uri } },
      }, 1000, 0)
      if resp and resp.result then
        vim.lsp.util.apply_workspace_edit(resp.result, client.offset_encoding)
      end
    end
  end

  if vim.api.nvim_get_option_value("modified", { buf = 0 }) then
    vim.cmd.w()
  end

  local old_bufnr = vim.api.nvim_get_current_buf()
  vim.cmd.exe({ args = { [["norm! \<C-^>"]] } })
  local _, error = vim.uv.fs_rename(old_path, new_path)
  if error ~= nil then
    vim.cmd.exe({ args = { [["norm! \<C-^>"]] } })
    print_error("Failed to rename: " .. error)
    return
  end
  vim.cmd.e({ args = { new_path } })
  vim.api.nvim_buf_delete(old_bufnr, { force = true })

  for _, client in ipairs(clients) do
    if client:supports_method("workspace/didRenameFiles") then
      client:notify("workspace/didRenameFiles", {
        files = { { oldUri = old_uri, newUri = new_uri } },
      })
    end
  end
end, { nargs = 1, desc = "Rename the current file" })

local last_runner_command = ""
local runner_window_height = 10

---@param cmd string
local function run_in_runner_terminal(cmd)
  local original_win = vim.api.nvim_get_current_win()

  local bufnr = vim.fn.bufnr("^runner$")
  if bufnr ~= -1 then
    if vim.bo[bufnr].buftype ~= "terminal" then
      print_error("Buffer 'runner' exists but is not a terminal")
      return
    end
    local chan_info = vim.api.nvim_get_chan_info(vim.bo[bufnr].channel)
    if chan_info.id == nil or chan_info.exitcode ~= -1 then
      -- The terminal's job died; wipe it so its name can be reused.
      vim.api.nvim_buf_delete(bufnr, { force = true })
      bufnr = -1
    end
  end

  if bufnr == -1 then
    vim.cmd("botright split")
    vim.api.nvim_win_resize(0, -1, runner_window_height, {})
    vim.cmd.terminal()
    bufnr = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_name(bufnr, "runner")
  elseif vim.fn.bufwinid(bufnr) == -1 then
    vim.cmd("botright split")
    vim.api.nvim_win_resize(0, -1, runner_window_height, {})
    vim.api.nvim_win_set_buf(0, bufnr)
  end

  vim.fn.chansend(vim.bo[bufnr].channel, cmd .. "\n")

  -- Put the cursor on the last line so the window follows the output.
  local last_line = vim.api.nvim_buf_line_count(bufnr)
  for _, win in ipairs(vim.fn.win_findbuf(bufnr)) do
    vim.api.nvim_win_set_cursor(win, { last_line, 0 })
  end

  if vim.api.nvim_win_is_valid(original_win) then
    vim.api.nvim_set_current_win(original_win)
  end
end

vim.keymap.set("n", "<Leader>r", function()
  local cmd = last_runner_command
  if cmd == "" then
    cmd = vim.fn.input("Command: ")
    if cmd == "" then
      return
    end
  end
  last_runner_command = cmd
  run_in_runner_terminal(cmd)
end, { desc = "Run the command in the 'runner' terminal" })

vim.keymap.set("n", "<Leader>R", function()
  local cmd = vim.fn.input("Command: ", last_runner_command)
  if cmd == "" then
    return
  end
  last_runner_command = cmd
  run_in_runner_terminal(cmd)
end, { desc = "Change and run the command in the 'runner' terminal" })

vim.api.nvim_create_user_command("SvelteServer", function()
  if vim.fn.bufnr("^server$") ~= -1 then
    print_error("Buffer 'server' already exists")
    return
  end

  vim.cmd.tabnew()
  vim.cmd.terminal()
  vim.cmd("keepalt f server")
  local bufnr = vim.api.nvim_get_current_buf()
  vim.fn.chansend(vim.bo[bufnr].channel, "npm run dev\n")
end, { desc = "Start the Svelte dev server in a new tab" })

-- Neovim scrolls an unfocused terminal's scrollback instead of forwarding the
-- wheel to its program, and doesn't expose whether the program enabled mouse
-- tracking. So forward to the 'claude' terminal only, identified by name: a
-- program without mouse tracking would receive the sequence as literal input.
-- See docs/terminal-mouse-forwarding.md.

-- SGR mouse encoding of wheel buttons 4-7.
local wheel_button = { up = 64, down = 65, left = 66, right = 67 }

---@param bufnr integer
---@param direction "up" | "down" | "left" | "right"
---@param col integer 1-based, relative to the terminal window
---@param row integer 1-based, relative to the terminal window
---@param ticks integer
local function send_wheel(bufnr, direction, col, row, ticks)
  local chan = vim.bo[bufnr].channel
  if chan == 0 or ticks < 1 then
    return
  end
  local seq = string.format("\27[<%d;%d;%dM", wheel_button[direction], col, row)
  vim.fn.chansend(chan, seq:rep(ticks))
end

---@param direction "up" | "down" | "left" | "right"
---@param key string Returned when the pointer is elsewhere
local function forward_wheel_to_claude(direction, key)
  return function()
    local bufnr = vim.fn.bufnr("^claude$")
    if bufnr == -1 or vim.bo[bufnr].buftype ~= "terminal" then
      return key
    end
    local pos = vim.fn.getmousepos()
    if pos.winid == 0 or vim.api.nvim_win_get_buf(pos.winid) ~= bufnr then
      return key
    end
    send_wheel(bufnr, direction, pos.wincol, pos.winrow, 1)
    return ""
  end
end

-- In the claude buffer's Normal mode, the scroll keys would move Neovim's view
-- of the scrollback; scroll Claude Code itself instead, one wheel tick per
-- line. The event is aimed at the window's center, where the transcript is.
---@param bufnr integer
local function set_claude_scroll_keymaps(bufnr)
  ---@param win integer
  local function half_page(win)
    return vim.v.count > 0 and vim.v.count or vim.wo[win].scroll
  end
  ---@param win integer
  local function full_page(win)
    return vim.v.count1 * math.max(vim.api.nvim_win_get_height(win) - 2, 1)
  end
  local function line()
    return vim.v.count1
  end

  for _, spec in ipairs({
    { lhs = "<C-d>", direction = "down", lines = half_page },
    { lhs = "<C-u>", direction = "up", lines = half_page },
    { lhs = "<C-f>", direction = "down", lines = full_page },
    { lhs = "<C-b>", direction = "up", lines = full_page },
    { lhs = "<C-e>", direction = "down", lines = line },
    { lhs = "<C-y>", direction = "up", lines = line },
  }) do
    vim.keymap.set("n", spec.lhs, function()
      local win = vim.api.nvim_get_current_win()
      send_wheel(
        bufnr,
        spec.direction,
        math.ceil(vim.api.nvim_win_get_width(win) / 2),
        math.ceil(vim.api.nvim_win_get_height(win) / 2),
        spec.lines(win)
      )
    end, { buf = bufnr, desc = "Scroll Claude Code" })
  end
end

for _, spec in ipairs({
  { lhs = "<ScrollWheelUp>", direction = "up" },
  { lhs = "<ScrollWheelDown>", direction = "down" },
  { lhs = "<ScrollWheelLeft>", direction = "left" },
  { lhs = "<ScrollWheelRight>", direction = "right" },
}) do
  vim.keymap.set(
    { "n", "i", "x", "t" },
    spec.lhs,
    forward_wheel_to_claude(spec.direction, spec.lhs),
    { expr = true, silent = true }
  )
end

vim.api.nvim_create_user_command("Claude", function()
  if vim.fn.bufnr("^claude$") ~= -1 then
    print_error("Buffer 'claude' already exists")
    return
  end

  vim.cmd.vsplit()
  vim.cmd.terminal()
  vim.cmd("keepalt f claude")
  local bufnr = vim.api.nvim_get_current_buf()
  vim.fn.chansend(vim.bo[bufnr].channel, "claude\n")
  set_claude_scroll_keymaps(bufnr)
end, { desc = "Start Claude Code in a vertical split" })
