-- Vim settings
vim.keymap.set('n', '<space>', '<nop>', {silent=true, remap=false}) -- Unmap space
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.smartcase = true
vim.opt.hlsearch = true
vim.opt.incsearch = true
vim.opt.wildmenu = true
vim.opt.wildmode = {'longest', 'list', 'full'}
vim.opt.wildignore = {'*~', '*.pyc', '**/node_modules/**', '**/vendor/**', '**/.git/**', '.DS_Store'}
vim.opt.matchpairs:append({'<:>'})
vim.opt.list = true
vim.opt.listchars = {tab = '▸ ', trail = '·', extends = '❯', precedes = '❮', nbsp = '␣'}
vim.opt.fillchars = { fold = " " }
vim.opt.foldmethod = "indent"
vim.opt.foldenable = false
vim.opt.foldlevel = 99

vim.opt.termguicolors = true
vim.cmd('colorscheme desert')
vim.opt.background = 'dark'
vim.opt.cursorline = true
vim.opt.updatetime = 300
vim.opt.clipboard = 'unnamedplus'
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.mouse = 'a' -- Enable mouse support
vim.opt.completeopt = {'menu', 'menuone', 'noselect'} -- Better completion experience, specifically 1. don't auto-select 2. show menu even if there's only one match. How to use: <c-x><c-o> in insert mode
vim.opt.shortmess:append('c') -- Don't show the completion messages in the command line


-- save and quit
vim.keymap.set('n', '<c-w>x', ':x<CR>')
vim.keymap.set('n', '<c-w>X', ':xa<CR>')

-- Misc
vim.keymap.set('n', '<esc>', ':noh<CR>') -- Clear search highlights on escape
vim.keymap.set('n', 'g*', '*``zzcgn') -- Shortcut for the *cgn pattern: 
vim.keymap.set('t', '<esc>', '<C-\\><C-n>') -- Simplify terminal mode exit shortcut
-- Open terminal, move to bottom, set height to 10, and set the title
vim.keymap.set('n', '<leader><leader>', ':split<CR><C-w>r:term<CR>10<C-W>_<CR>:set titlestring=Terminal<CR>A')
-- Closes the terminal window
vim.keymap.set('t', '<leader><leader>', '<C-\\><C-n>:q<CR>')
-- When on top of a line like "// :set makeprg=php", copy the ":set makeprg=php" part and enter it into the command line so that I can press Enter to execute it
vim.keymap.set('n', '<leader>n', '0f:<right>vg_y:<C-r>"<CR>')

-- Window navigation shortcuts in normal, insert & terminal modes
vim.keymap.set('n', '<C-h>', '<C-w>h')
vim.keymap.set('n', '<C-j>', '<C-w>j')
vim.keymap.set('n', '<C-k>', '<C-w>k')
vim.keymap.set('n', '<C-l>', '<C-w>l')
vim.keymap.set('i', '<C-h>', '<C-o><C-w>h')
vim.keymap.set('i', '<C-j>', '<C-o><C-w>j')
vim.keymap.set('i', '<C-k>', '<C-o><C-w>k')
vim.keymap.set('i', '<C-l>', '<C-o><C-w>l')
vim.keymap.set('t', '<C-h>', '<C-\\><C-n><C-w>h')
vim.keymap.set('t', '<C-j>', '<C-\\><C-n><C-w>j')
vim.keymap.set('t', '<C-k>', '<C-\\><C-n><C-w>k')
vim.keymap.set('t', '<C-l>', '<C-\\><C-n><C-w>l')

-- Navigate quickfix list, location list, buffer list, tab list, window list
vim.keymap.set('n', '[g', vim.diagnostic.goto_next)
vim.keymap.set('n', ']g', vim.diagnostic.goto_prev)
vim.keymap.set('n', '[q', ':cprev<CR>')
vim.keymap.set('n', ']q', ':cnext<CR>')
vim.keymap.set('n', '[l', ':lprev<CR>')
vim.keymap.set('n', ']l', ':lnext<CR>')
vim.keymap.set('n', '[b', ':bprev<CR>')
vim.keymap.set('n', ']b', ':bnext<CR>')
vim.keymap.set('n', '[t', ':tabprev<CR>')
vim.keymap.set('n', ']t', ':tabnext<CR>')
vim.keymap.set('n', '[w', ':wincmd w<CR>')
vim.keymap.set('n', ']w', ':wincmd W<CR>')

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable", -- latest stable release
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
    -- local working copy: the agent types into the same buffer you edit
    -- (a dir spec, not a repo URL: edits in that checkout are live;
    -- loaded lazily the first time one of its commands is used)
    {
        dir = "/home/marian/projects/agent-type-with-me/nvim-plugin/agent-type-with-me",
        name = "agent-type-with-me",
        cmd = {
            "AgentTypeStart",
            "AgentTypeStop",
            "AgentTypeMode",
            "AgentTypeStatus",
            "AgentTypeAnswer",
            "AgentTypeAsk",
            "AgentTypeDebug",
        },
    },
    { "shortcuts/no-neck-pain.nvim", commit = "55f69b7ff536303dcd37460d7cbced9691b3f0a2" },
    { 'nvim-treesitter/nvim-treesitter', commit = "cf12346a3414fa1b06af75c79faebe7f76df080a" }, -- last commit of the legacy master branch; main is a breaking rewrite
    -- $ sudo apt install ripgrep fd-find
    -- $ git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf && ~/.fzf/install
    { 'nvim-telescope/telescope.nvim',
        commit = '1e1bab730218eaf97fce743be3f56e51075928ac',
        cmd = { 'Telescope' },
        dependencies = {
            'nvim-lua/plenary.nvim',
        },
        keys = {
            { '<leader>ff', function() require('telescope.builtin').find_files() end, desc = 'Find files' },
            { '<leader>fg', function() require('telescope.builtin').live_grep() end, desc = 'Live grep' },
            { '<leader>fb', function() require('telescope.builtin').buffers() end, desc = 'Buffers' },
            { '<leader>fh', function() require('telescope.builtin').help_tags() end, desc = 'Help tags' },
            { '<leader>gb', function() require('telescope.builtin').git_branches() end, desc = 'Git branches' },
            { '<leader>gs', function() require('telescope.builtin').git_status() end, desc = 'Git status' },
            { '<leader>gh', function() require('telescope.builtin').git_bcommits() end, desc = 'Git buffer commits' },
            { '<leader>gf', function() require('telescope.builtin').git_files() end, desc = 'Git files' },
        },
    },
    { 'neovim/nvim-lspconfig', commit = '993d048db0d83d8e8ba3f9cb376456321acdcce3' },
    {
        'tpope/vim-fugitive',
        cmd = {
            'Git', 'G',
            'Gadd', 'Gam', 'Gamend', 'Gblame', 'Gcapture', 'Gclog',
            'Gcommit', 'Gdiffsplit', 'Gdrop', 'Gedit', 'Gfetch', 'Ggrep',
            'Ghdiffsplit', 'Gitadd', 'Glgrep', 'Gllog', 'Gmerge', 'Gpedit',
            'Gpull', 'Gpush', 'Gread', 'Grebase', 'Gsplit', 'Gstatus',
            'Gtabedit', 'Gvdiffsplit', 'Gvsplit', 'Gwrite',
        },
    },
    {
      "vimwiki/vimwiki",
      commit = "a54a3002e229c4b43d69ced170ff77663a5b2c40",
      cmd = { "VimwikiIndex", "VimwikiTabIndex", "VimwikiDiaryIndex", "VimwikiMakeDiaryNote", "VimwikiTabMakeDiaryNote", "VimwikiMakeTomorrowDiaryNote" },
      event = "BufEnter *.wiki",
      keys = {
          "<leader>ww",
          { "<leader>wW", ':VimwikiTabIndex<CR>', { desc = 'Vimwiki Open Index in a new tab' } },
          { "<leader>wt", ":VimwikiMakeDiaryNote<CR>", { desc = 'Vimwiki Make Today Diary Note' } },
          { "<leader>wT", ":VimwikiTabMakeDiaryNote<CR>", { desc = 'Vimwiki Make Today Diary Note, but open in a new tab instead' } },
          { "<leader>w+", ':VimwikiMakeTomorrowDiaryNote<CR>', { desc = 'Vimwiki Make Tomorrow Diary Note' } },

      },
      init = function()
        vim.g.vimwiki_list = {
          {
            path = "~/wiki/",
            syntax = "markdown",
            ext = "wiki",
            auto_tags = 1,
            auto_generate_links = 1,
            auto_generate_tags = 1,
            auto_diary_index = 1,
            table_mappings = 0,
          },
        }
        vim.g.vimwiki_key_mappings = {
          table_mappings = 0, -- disable table mappings
        }
        vim.g.vimwiki_ext2syntax = {
          [".wiki"] = "markdown",
        }
      end,
    },
    { 'stevearc/oil.nvim',
        commit = 'd3733d933833a0e59b813ecec99341527adf0c28',
        lazy = false, -- required to be able to do `$ nvim .`
        opts = { default_file_explorer = true },
        keys = {
            { "-", "<CMD>Oil<CR>", { desc = "Open parent directory" } },
        },
    },
})

--- $ npm i -g pyright
vim.lsp.enable("pyright")
vim.lsp.enable("rust_analyzer")

-- Use LspAttach autocommand to only map the following keys
-- after the language server attaches to the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('UserLspConfig', {}),
  callback = function(ev)
    -- Enable completion triggered by <c-x><c-o>
    vim.bo[ev.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'

    -- Buffer local mappings.
    -- See `:help vim.lsp.*` for documentation on any of the below functions
    local opts = { buffer = ev.buf }
    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
    vim.keymap.set('n', 'gk', vim.lsp.buf.hover, opts)
    vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', 'gK', vim.lsp.buf.signature_help, opts)
    vim.keymap.set('n', '<leader>wa', vim.lsp.buf.add_workspace_folder, opts)
    vim.keymap.set('n', '<leader>wr', vim.lsp.buf.remove_workspace_folder, opts)
    vim.keymap.set('n', '<leader>wl', function()
      print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, opts)
    vim.keymap.set('n', '<leader>D', vim.lsp.buf.type_definition, opts)
    vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)
    vim.keymap.set({ 'n', 'v' }, '<leader>ca', vim.lsp.buf.code_action, opts)
    vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
    vim.keymap.set('n', '<leader>F', function()
      vim.lsp.buf.format { async = true }
    end, opts)
  end,
})

require'nvim-treesitter.configs'.setup{
  ensure_installed = {
    'bash',
    'css',
    'go',
    'gomod',
    'html',
    'javascript',
    'json',
    'lua',
    'markdown',
    'markdown_inline',
    'python',
    'query',
    'rust',
    'tmux',
    'toml',
    'tsx',
    'typescript',
    'vim',
    'vimdoc',
    'yaml'
  },
  sync_install = false,
  auto_install = true,
  highlight = { enable = true },
  additional_vim_regex_highlighting = false,
  disable = function(lang, buf)
      local max_filesize = 100 * 1024 -- 100 KB
      local ok, stats = pcall(vim.loop.fs_stat, vim.api.nvim_buf_get_name(buf))
      if ok and stats and stats.size > max_filesize then
          return true
      end
  end,
}

require("no-neck-pain").setup({
    width = 120,
    mappings = { enabled = true },
    autocmds = { enableOnVimEnter = true },
})

if vim.fn.executable("rg") == 1 then
  vim.o.grepprg = "rg --vimgrep --smart-case"
  vim.o.grepformat = "%f:%l:%c:%m"
end
