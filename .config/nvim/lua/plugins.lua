-- Plugins (Lazy.nvim)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
    vim.fn.system({
        "git",
        "clone",
        "--filter=blob:none",
        "https://github.com/folke/lazy.nvim.git",
        "--branch=stable",
        lazypath,
    })
    if vim.v.shell_error ~= 0 then
        vim.notify("Failed to clone lazy.nvim", vim.log.levels.ERROR)
        return
    end
end
vim.opt.rtp:prepend(lazypath)

-- Load impasto's live palette when present on desktop; fall back to Catppuccin Mocha on headless hosts.
local state_dir = vim.env.XDG_STATE_HOME or (vim.env.HOME .. "/.local/state")
local impasto_rtp = state_dir .. "/quickshell/nvim"
local use_impasto = vim.fn.filereadable(impasto_rtp .. "/colors/impasto.lua") == 1
if use_impasto then
    vim.opt.rtp:prepend(impasto_rtp)
    vim.cmd.colorscheme("impasto")
end

require("lazy").setup({
    {
        "catppuccin/nvim",
        name = "catppuccin",
        lazy = use_impasto,
        priority = 1000,
        config = function()
            require("catppuccin").setup({
                flavour = "mocha",
                auto_integrations = false,
                integrations = {
                    blink_cmp = { style = "bordered" },
                    gitsigns = true,
                    mini = { enabled = true },
                    native_lsp = { enabled = true },
                    render_markdown = true,
                    snacks = { enabled = true },
                    treesitter = true,
                },
            })
            if not use_impasto then
                vim.cmd.colorscheme("catppuccin-mocha")
            end
        end,
    },

    {
        "folke/snacks.nvim",
        priority = 1000,
        lazy = false,
        opts = {
            bigfile = { enabled = true },
            bufdelete = { enabled = true },
            indent = { enabled = true },
            input = { enabled = true },
            lazygit = { enabled = true },
            notifier = { enabled = true, timeout = 3000 },
            quickfile = { enabled = true },
            picker = {
                enabled = true,
                sources = {
                    files = { hidden = true },
                    grep = { hidden = true },
                },
                win = {
                    input = {
                        keys = {
                            ["<Esc>"] = { "close", mode = { "n", "i" } },
                        },
                    },
                },
            },
        },
        keys = {
            {
                "<leader>sf",
                function()
                    Snacks.picker.files()
                end,
                desc = "Search files",
            },
            {
                "<leader>sg",
                function()
                    Snacks.picker.grep()
                end,
                desc = "Search in project (grep)",
            },
            {
                "<leader>sw",
                function()
                    Snacks.picker.grep_word()
                end,
                mode = { "n", "x" },
                desc = "Search word or selection",
            },
            {
                "<leader>sb",
                function()
                    Snacks.picker.buffers()
                end,
                desc = "Search buffers",
            },
            {
                "<leader>sd",
                function()
                    Snacks.picker.diagnostics()
                end,
                desc = "Search diagnostics",
            },
            {
                "<leader>ss",
                function()
                    Snacks.picker.lsp_symbols()
                end,
                desc = "Search symbols",
            },
            {
                "<leader>sk",
                function()
                    Snacks.picker.keymaps()
                end,
                desc = "Search keymaps",
            },
            {
                "<leader>sr",
                function()
                    Snacks.picker.resume()
                end,
                desc = "Resume last search",
            },
            {
                "<leader>gg",
                function()
                    Snacks.lazygit()
                end,
                desc = "Open Lazygit",
            },
        },
    },

    {
        "mikavilpas/yazi.nvim",
        event = "VeryLazy",
        dependencies = { "nvim-lua/plenary.nvim" },
        init = function()
            vim.g.loaded_netrwPlugin = 1
        end,
        keys = {
            {
                "<leader>e",
                mode = { "n", "v" },
                "<cmd>Yazi<cr>",
                desc = "Open yazi at current file",
            },
            {
                "<leader>E",
                "<cmd>Yazi cwd<cr>",
                desc = "Open yazi in working directory",
            },
        },
        opts = {
            open_for_directories = true,
            keymaps = {
                show_help = "<f1>",
            },
        },
    },

    {
        "akinsho/bufferline.nvim",
        version = "*",
        event = "VeryLazy",
        dependencies = "nvim-tree/nvim-web-devicons",
        opts = {
            options = {
                mode = "buffers",
                numbers = "none",
                diagnostics = "nvim_lsp",
                always_show_bufferline = false,
                show_buffer_close_icons = false,
                show_close_icon = false,
                separator_style = "thin",
            },
        },
    },

    {
        "nvim-lualine/lualine.nvim",
        event = "VeryLazy",
        dependencies = "nvim-tree/nvim-web-devicons",
        opts = {
            options = {
                theme = use_impasto and "auto" or "catppuccin-nvim",
                globalstatus = true,
                component_separators = { left = "│", right = "│" },
                section_separators = { left = "", right = "" },
            },
            sections = {
                lualine_a = { "mode" },
                lualine_b = { "branch", "diff", "diagnostics" },
                lualine_c = { { "filename", path = 1 } },
                lualine_x = { "encoding", "filetype" },
                lualine_y = { "progress" },
                lualine_z = { "location" },
            },
        },
    },

    {
        "nvim-treesitter/nvim-treesitter",
        event = { "BufReadPost", "BufNewFile", "VeryLazy" },
        build = ":TSUpdate",
        config = function()
            local treesitter = require("nvim-treesitter")
            local parsers = {
                "python",
                "lua",
                "bash",
                "json",
                "yaml",
                "toml",
                "markdown",
                "markdown_inline",
            }
            local installed = treesitter.get_installed("parsers")
            local missing = vim.tbl_filter(function(parser)
                return not vim.list_contains(installed, parser)
            end, parsers)

            if #missing > 0 then
                local ok, result = treesitter.install(missing, { summary = true }):pwait(60000)
                if not ok or not result then
                    vim.notify("nvim-treesitter parser installation failed: " .. tostring(result), vim.log.levels.ERROR)
                end
            end
        end,
    },

    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            vim.lsp.config("ty", {
                settings = {
                    ty = {
                        diagnosticMode = "workspace",
                        inlayHints = {
                            variableTypes = true,
                            callArgumentNames = true,
                        },
                        completions = { autoImport = false },
                    },
                },
            })

            vim.lsp.config("lua_ls", {
                settings = {
                    Lua = {
                        runtime = { version = "LuaJIT" },
                        diagnostics = { globals = { "vim", "Snacks" } },
                        workspace = {
                            checkThirdParty = false,
                            library = { vim.env.VIMRUNTIME },
                        },
                        telemetry = { enable = false },
                    },
                },
            })

            local servers = {
                ty = "ty",
                lua_ls = "lua-language-server",
                bashls = "bash-language-server",
                marksman = "marksman",
            }
            for name, binary in pairs(servers) do
                if vim.fn.executable(binary) == 1 then
                    vim.lsp.enable(name)
                end
            end

            vim.api.nvim_create_autocmd("LspAttach", {
                callback = function(args)
                    local client = vim.lsp.get_client_by_id(args.data.client_id)
                    if client and client:supports_method("textDocument/inlayHint", args.buf) then
                        vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
                    end

                    local function map(lhs, rhs, desc)
                        vim.keymap.set("n", lhs, rhs, { buffer = args.buf, desc = desc })
                    end
                    map("gd", function()
                        Snacks.picker.lsp_definitions()
                    end, "Go to definition")
                    map("grr", function()
                        Snacks.picker.lsp_references()
                    end, "Find references")
                    map("gri", function()
                        Snacks.picker.lsp_implementations()
                    end, "Go to implementation")
                    map("grt", function()
                        Snacks.picker.lsp_type_definitions()
                    end, "Go to type definition")
                    map("<leader>rn", vim.lsp.buf.rename, "Rename symbol")
                    map("<leader>ca", vim.lsp.buf.code_action, "Code action")

                    local ok, clue = pcall(require, "mini.clue")
                    if ok then
                        clue.ensure_buf_triggers(args.buf)
                    end
                end,
            })
        end,
    },

    {
        "saghen/blink.cmp",
        -- main is v2, which needs saghen/blink.lib plus a rust build; track the release instead
        version = "*",
        event = { "InsertEnter", "CmdlineEnter" },
        opts = {
            sources = { default = { "lsp", "path", "buffer" } },
            signature = {
                enabled = true,
                window = { border = "rounded", show_documentation = true },
            },
            keymap = {
                ["<CR>"] = { "accept", "fallback" },
                ["<Tab>"] = { "select_next", "fallback" },
                ["<S-Tab>"] = { "select_prev", "fallback" },
                ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
                ["<C-e>"] = { "hide", "fallback" },
            },
            completion = {
                menu = { border = "rounded" },
                documentation = {
                    auto_show = true,
                    window = { border = "rounded" },
                },
            },
        },
    },

    {
        "stevearc/conform.nvim",
        event = { "BufWritePre" },
        opts = {
            formatters_by_ft = {
                python = { "ruff_fix", "ruff_organize_imports", "ruff_format" },
                lua = { "stylua" },
                toml = { "taplo" },
                yaml = { "yamlfmt" },
                sh = { "shfmt" },
                bash = { "shfmt" },
            },
            format_on_save = { timeout_ms = 500, lsp_format = "fallback" },
        },
    },

    {
        "mfussenegger/nvim-lint",
        event = { "BufReadPre", "BufWritePost" },
        config = function()
            local lint = require("lint")
            lint.linters_by_ft = {
                sh = { "shellcheck" },
                bash = { "shellcheck" },
            }
            vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost" }, {
                callback = function(args)
                    -- lint.try_lint() targets the current buffer, so run it in the event buffer
                    vim.api.nvim_buf_call(args.buf, function()
                        lint.try_lint()
                    end)
                end,
            })
        end,
    },

    {
        "lewis6991/gitsigns.nvim",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            require("gitsigns").setup({
                current_line_blame = true,
                current_line_blame_opts = { delay = 250 },
            })
        end,
    },

    {
        "sphamba/smear-cursor.nvim",
        event = "VeryLazy",
        opts = {
            stiffness = 0.9,
            trailing_stiffness = 0.9,
            distance_stop_animating = 0.5,
        },
    },

    {
        "nvim-mini/mini.cursorword",
        version = "*",
        event = { "BufReadPost", "BufNewFile" },
        opts = {},
    },

    {
        "nvim-mini/mini.surround",
        version = "*",
        event = "VeryLazy",
        opts = {},
    },

    {
        "nvim-mini/mini.clue",
        version = "*",
        event = "VeryLazy",
        opts = function()
            local clue = require("mini.clue")
            return {
                triggers = {
                    { mode = { "n", "x" }, keys = "<Leader>" },
                    { mode = { "n", "x" }, keys = "g" },
                    { mode = { "n", "x" }, keys = "z" },
                    { mode = "n", keys = "[" },
                    { mode = "n", keys = "]" },
                    { mode = "n", keys = "<C-w>" },
                },
                clues = {
                    clue.gen_clues.g(),
                    clue.gen_clues.z(),
                    clue.gen_clues.windows(),
                    { mode = "n", keys = "<Leader>s", desc = "+Search" },
                    { mode = "n", keys = "<Leader>g", desc = "+Git" },
                },
            }
        end,
    },

    {
        "MeanderingProgrammer/render-markdown.nvim",
        dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
        ft = { "markdown" },
        opts = {},
    },
}, {
    rocks = { enabled = false },
    ui = { border = "rounded" },
    performance = {
        rtp = {
            disabled_plugins = {
                "gzip",
                "matchit",
                "netrwPlugin",
                "tarPlugin",
                "tohtml",
                "tutor",
                "zipPlugin",
            },
        },
    },
})
