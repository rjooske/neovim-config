local M = {}

local gitsigns = require("gitsigns")
local snippy_mapping = require("snippy.mapping")
local telescope_builtin = require("telescope.builtin")

---@param key string
---@return string
local function jump_with_mark(key)
  if vim.v.count1 > 1 then
    return "m'" .. vim.v.count1 .. key
  else
    return key
  end
end

---Gitsigns acts on the whole hunk unless handed an explicit line range, so pass
---the selection when called from visual mode.
---@param f fun(range?: [integer, integer])
---@return fun()
local function on_hunk_or_selection(f)
  return function()
    local mode = vim.fn.mode()
    if mode == "v" or mode == "V" then
      f({ vim.fn.line("."), vim.fn.line("v") })
    else
      f()
    end
  end
end

---@class NonExprKeymap
---@field mode string | string[]
---@field lhs string
---@field rhs string | fun()
---@field desc string

---@class ExprKeymap
---@field mode string | string[]
---@field lhs string
---@field rhs fun(): string
---@field desc string
---@field expr true

---@alias Keymap NonExprKeymap | ExprKeymap

---@type Keymap[]
M.keymaps = {
  {
    mode = { "n", "x" },
    lhs = "j",
    rhs = function()
      return jump_with_mark("j")
    end,
    desc = "Leave a mark when moving down multiple lines at once",
    expr = true,
  },
  {
    mode = { "n", "x" },
    lhs = "k",
    rhs = function()
      return jump_with_mark("k")
    end,
    desc = "Leave a mark when moving up multiple lines at once",
    expr = true,
  },

  {
    mode = "n",
    lhs = "Q",
    rhs = function()
      local reg = vim.fn.reg_recorded()
      return reg == "" and "" or ("@" .. reg)
    end,
    desc = "Replay last recorded register",
    expr = true,
  },
  {
    mode = "x",
    lhs = "Q",
    rhs = function()
      if vim.fn.mode() == "V" then
        return ":normal! @" .. vim.fn.reg_recorded() .. "<CR>"
      end
      return "Q"
    end,
    desc = "Replay last recorded register on each selected line",
    expr = true,
  },

  {
    mode = "n",
    lhs = "<Leader>w",
    rhs = "<Cmd>w<CR>",
    desc = "Save",
  },
  {
    mode = "n",
    lhs = "<Leader>W",
    rhs = "<Cmd>noautocmd w<CR>",
    desc = "Save without formatting",
  },
  {
    mode = "n",
    lhs = "<Leader>q",
    rhs = "<Cmd>close<CR>",
    desc = "Close window except last one",
  },
  {
    mode = "n",
    lhs = "<Leader><Leader>q",
    rhs = "<Cmd>qa<CR>",
    desc = "Close all windows",
  },
  {
    mode = "n",
    lhs = "<Leader><Leader><Leader>q",
    rhs = "<Cmd>cq<CR>",
    desc = "Exit with error code",
  },
  {
    mode = "n",
    lhs = "<Esc>",
    rhs = "<Cmd>noh<CR>",
    desc = "Clear search highlights",
  },
  {
    mode = "x",
    lhs = "/",
    rhs = [[<Esc>/\%V]],
    desc = "Search within visual selection",
  },

  {
    mode = { "n", "x" },
    lhs = "<Leader>y",
    rhs = '"+y',
    desc = "`y` with `+` register",
  },
  {
    mode = "n",
    lhs = "<Leader>Y",
    rhs = '"+y$',
    desc = "`Y` with `+` register",
  },
  {
    mode = "x",
    lhs = "<Leader>Y",
    rhs = '"+Y',
    desc = "`Y` with `+` register",
  },
  {
    mode = { "n", "x" },
    lhs = "<Leader>p",
    rhs = '"+p',
    desc = "`p` with `+` register",
  },
  {
    mode = { "n", "x" },
    lhs = "<Leader>P",
    rhs = '"+P',
    desc = "`P` with `+` register",
  },

  {
    mode = "n",
    lhs = "<Leader>t",
    rhs = "<Cmd>vsplit | terminal<CR>",
    desc = "Open terminal in a vertical split",
  },
  {
    mode = "n",
    lhs = "<Leader>T",
    rhs = "<Cmd>split | terminal<CR>",
    desc = "Open terminal in a horizontal split",
  },

  {
    mode = { "n", "t" },
    lhs = "<M-h>",
    rhs = "<Cmd>:wincmd h<CR>",
    desc = "Move cursor to the window on the left",
  },
  {
    mode = { "n", "t" },
    lhs = "<M-j>",
    rhs = "<Cmd>:wincmd j<CR>",
    desc = "Move cursor to the window below",
  },
  {
    mode = { "n", "t" },
    lhs = "<M-k>",
    rhs = "<Cmd>:wincmd k<CR>",
    desc = "Move cursor to the window above",
  },
  {
    mode = { "n", "t" },
    lhs = "<M-l>",
    rhs = "<Cmd>:wincmd l<CR>",
    desc = "Move cursor to the window on the right",
  },

  {
    mode = "n",
    lhs = "[t",
    rhs = "<Cmd>tabprevious<CR>",
    desc = "Previous tab page",
  },
  {
    mode = "n",
    lhs = "]t",
    rhs = "<Cmd>tabnext<CR>",
    desc = "Next tab page",
  },
  {
    mode = "n",
    lhs = "[T",
    rhs = "<Cmd>tabmove -1<CR>",
    desc = "Move the tab page to the left",
  },
  {
    mode = "n",
    lhs = "]T",
    rhs = "<Cmd>tabmove +1<CR>",
    desc = "Move the tab page to the right",
  },

  {
    mode = "n",
    lhs = "[q",
    rhs = "<Cmd>cprevious<CR>zz",
    desc = "Previous quickfix",
  },
  {
    mode = "n",
    lhs = "]q",
    rhs = "<Cmd>cnext<CR>zz",
    desc = "Next quickfix",
  },
  {
    mode = "n",
    lhs = "[Q",
    rhs = "<Cmd>cfirst<CR>zz",
    desc = "First quickfix",
  },
  {
    mode = "n",
    lhs = "]Q",
    rhs = "<Cmd>clast<CR>zz",
    desc = "Last quickfix",
  },

  {
    mode = "n",
    lhs = "<Leader>o",
    rhs = telescope_builtin.find_files,
    desc = "Find files (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fo",
    rhs = function()
      telescope_builtin.oldfiles({ only_cwd = true })
    end,
    desc = "Recently opened files in current directory (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>O",
    rhs = function()
      telescope_builtin.oldfiles({ only_cwd = false })
    end,
    desc = "Recently opened files (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>b",
    rhs = telescope_builtin.buffers,
    desc = "Find buffers (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fg",
    rhs = telescope_builtin.live_grep,
    desc = "Live-grep in current directory (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fq",
    rhs = telescope_builtin.quickfix,
    desc = "Open quickfix (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fh",
    rhs = telescope_builtin.help_tags,
    desc = "Find help (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fs",
    rhs = telescope_builtin.current_buffer_fuzzy_find,
    desc = "Find lines in current buffer (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fc",
    rhs = telescope_builtin.command_history,
    desc = "Find command history (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fk",
    rhs = function()
      telescope_builtin.keymaps({ show_plug = false })
    end,
    desc = "Find keymaps (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>gs",
    rhs = telescope_builtin.git_status,
    desc = "Git status (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fd",
    rhs = telescope_builtin.diagnostics,
    desc = "Find diagnostics (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fD",
    rhs = function()
      telescope_builtin.diagnostics({ bufnr = 0 })
    end,
    desc = "Find diagnostics in current buffer (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fe",
    rhs = function()
      telescope_builtin.diagnostics({
        severity_limit = vim.diagnostic.severity.ERROR,
      })
    end,
    desc = "Find error diagnostics (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fE",
    rhs = function()
      telescope_builtin.diagnostics({
        bufnr = 0,
        severity_limit = vim.diagnostic.severity.ERROR,
      })
    end,
    desc = "Find error diagnostics in current buffer (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fy",
    rhs = telescope_builtin.lsp_dynamic_workspace_symbols,
    desc = "Query workspace symbols (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>fu",
    rhs = telescope_builtin.resume,
    desc = "Resume Telescope session (Telescope)",
  },

  {
    mode = { "n", "i", "s" },
    lhs = "<S-Tab>",
    rhs = snippy_mapping.previous("<S-Tab>"),
    desc = "Previous snippet tabstop (Snippy)",
  },
  {
    mode = { "n", "i", "s" },
    lhs = "<Tab>",
    rhs = snippy_mapping.next("<Tab>"),
    desc = "Next snippet tabstop (Snippy)",
  },
  {
    mode = "x",
    lhs = "<Tab>",
    rhs = snippy_mapping.cut_text,
    desc = "Cut text (Snippy)",
  },
  {
    mode = "n",
    lhs = "g<Tab>",
    rhs = snippy_mapping.cut_text,
    desc = "Cut text (Snippy)",
  },

  {
    mode = { "n", "x" },
    lhs = "[h",
    rhs = function()
      gitsigns.nav_hunk("prev")
    end,
    desc = "Previous hunk (Gitsigns)",
  },
  {
    mode = { "n", "x" },
    lhs = "]h",
    rhs = function()
      gitsigns.nav_hunk("next")
    end,
    desc = "Next hunk (Gitsigns)",
  },
  {
    mode = { "n", "x" },
    lhs = "<Leader>hs",
    rhs = on_hunk_or_selection(gitsigns.stage_hunk),
    desc = "Stage or unstage hunk (Gitsigns)",
  },
  {
    mode = { "n", "x" },
    lhs = "<Leader>hr",
    rhs = on_hunk_or_selection(gitsigns.reset_hunk),
    desc = "Reset hunk (Gitsigns)",
  },
  {
    mode = { "n", "x" },
    lhs = "<Leader>hp",
    rhs = on_hunk_or_selection(gitsigns.preview_hunk_inline),
    desc = "Preview hunk inline (Gitsigns)",
  },

  {
    mode = "n",
    lhs = "<Leader>xl",
    rhs = ":TSJToggle<CR>",
    desc = "Split or join nodes (Treesj)",
  },
  {
    mode = "n",
    lhs = "<Leader>xk",
    rhs = ":TSJSplit<CR>",
    desc = "Split nodes (Treesj)",
  },
  {
    mode = "n",
    lhs = "<Leader>xj",
    rhs = ":TSJJoin<CR>",
    desc = "Join nodes (Treesj)",
  },
}

local function as_jump(f)
  return function()
    vim.cmd("normal m'")
    f()
  end
end

---@param bufnr integer
local function open_diagnostic_float(_, bufnr)
  vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
end

---@type Keymap[]
M.lsp_keymaps = {
  {
    mode = "i",
    lhs = "<C-k>",
    rhs = vim.lsp.buf.signature_help,
    desc = "Signature help",
  },

  {
    mode = "n",
    lhs = "gl",
    rhs = vim.diagnostic.open_float,
    desc = "Diagnostics on the current line",
  },
  {
    mode = "n",
    lhs = "[d",
    rhs = function()
      vim.diagnostic.jump({
        count = -1,
        on_jump = open_diagnostic_float,
      })
    end,
    desc = "Previous diagnostic",
  },
  {
    mode = "n",
    lhs = "]d",
    rhs = function()
      vim.diagnostic.jump({
        count = 1,
        on_jump = open_diagnostic_float,
      })
    end,
    desc = "Next diagnostic",
  },
  {
    mode = "n",
    lhs = "[e",
    rhs = function()
      vim.diagnostic.jump({
        count = -1,
        on_jump = open_diagnostic_float,
        severity = vim.diagnostic.severity.ERROR,
      })
    end,
    desc = "Previous error diagnostic",
  },
  {
    mode = "n",
    lhs = "]e",
    rhs = function()
      vim.diagnostic.jump({
        count = 1,
        on_jump = open_diagnostic_float,
        severity = vim.diagnostic.severity.ERROR,
      })
    end,
    desc = "Next error diagnostic",
  },

  {
    mode = "n",
    lhs = "K",
    rhs = vim.lsp.buf.hover,
    desc = "Hover",
  },
  {
    mode = "n",
    lhs = "gD",
    rhs = vim.lsp.buf.declaration,
    desc = "Declaration",
  },
  {
    mode = "n",
    lhs = "gd",
    rhs = as_jump(telescope_builtin.lsp_definitions),
    desc = "Definitions (Telescope)",
  },
  {
    mode = "n",
    lhs = "gi",
    rhs = as_jump(telescope_builtin.lsp_implementations),
    desc = "Implementations (Telescope)",
  },
  {
    mode = "n",
    lhs = "gr",
    rhs = as_jump(telescope_builtin.lsp_references),
    desc = "References (Telescope)",
  },
  {
    mode = "n",
    lhs = "gy",
    rhs = as_jump(telescope_builtin.lsp_type_definitions),
    desc = "Type definitions (Telescope)",
  },
  {
    mode = "n",
    lhs = "<Leader>lr",
    rhs = vim.lsp.buf.rename,
    desc = "Rename",
  },
  {
    mode = "n",
    lhs = "<Leader>lf",
    rhs = "<Cmd>Format<CR>",
    desc = "Format",
  },
  {
    mode = "n",
    lhs = "<Leader>la",
    rhs = vim.lsp.buf.code_action,
    desc = "Code action",
  },
  {
    mode = "n",
    lhs = "<Leader>lw",
    rhs = vim.lsp.buf.document_highlight,
    desc = "Highlight word under cursor",
  },
  {
    mode = "n",
    lhs = "<Leader>le",
    rhs = vim.lsp.buf.clear_references,
    desc = "Clear word highlights",
  },
  {
    mode = "n",
    lhs = "<Leader>lR",
    rhs = "<Cmd>lsp restart<CR>",
    desc = "Restart all language servers",
  },
}

return M
