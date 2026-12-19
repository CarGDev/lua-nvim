-- ============================================================================
-- LSPCONFIG: Language Server Protocol configuration
-- ============================================================================
-- Configures LSP servers for code intelligence (completions, diagnostics,
-- go-to-definition, etc.). Sets up servers for Arduino, C/C++ (clangd), CSS,
-- Emmet, ESLint, Go, GraphQL, HTML, Lua, Prisma, Python, Svelte, Tailwind,
-- and TypeScript (using vtsls).
-- Includes smart buffer attachment logic to skip binary files and large files.
-- Integrates with cmp-nvim-lsp for completion capabilities. Disables virtual
-- text diagnostics in favor of tiny-inline-diagnostic plugin. Has LspAttach
-- autocmd for client-specific configuration.
-- ============================================================================
return {
  "neovim/nvim-lspconfig",
  event = { "BufReadPost", "BufNewFile" },
  dependencies = {
    "hrsh7th/cmp-nvim-lsp",
    { "antosha417/nvim-lsp-file-operations", config = true },
    { "folke/neodev.nvim", opts = {} },
  },
  config = function()
    local lspconfig = require("lspconfig")
    local util = require("lspconfig.util")
    local cmp_nvim_lsp = require("cmp_nvim_lsp")

    local capabilities = cmp_nvim_lsp.default_capabilities()

    local function mason_bin(name)
      local path = vim.fn.stdpath("data") .. "/mason/bin/" .. name
      return vim.fn.executable(path) == 1 and path or name
    end

    -- Enhanced error handling for LSP diagnostics
    -- NOTE: tiny-inline-diagnostic handles the display, so we disable virtual_text and float here
    vim.diagnostic.config({
      signs = true,
      update_in_insert = false,
      virtual_text = false,
      underline = true,
      severity_sort = true,
      float = false, -- Disabled - use <leader>sl for manual diagnostic float
    })

    -- Only attach to sensible buffers
    local function should_attach_lsp(bufnr)
      if type(bufnr) ~= "number" or bufnr == 0 then
        bufnr = vim.api.nvim_get_current_buf()
      end
      local ft = vim.bo[bufnr].filetype
      local name = vim.api.nvim_buf_get_name(bufnr)

      -- skip binaries / media
      local exts = {
        "png",
        "jpg",
        "jpeg",
        "gif",
        "svg",
        "ico",
        "bmp",
        "webp",
        "mp4",
        "avi",
        "mov",
        "wmv",
        "flv",
        "webm",
        "mkv",
        "mp3",
        "wav",
        "flac",
        "aac",
        "ogg",
        "pdf",
        "doc",
        "docx",
        "xls",
        "xlsx",
        "ppt",
        "pptx",
        "zip",
        "rar",
        "7z",
        "tar",
        "gz",
        "bz2",
        "exe",
        "dll",
        "so",
        "dylib",
        "bin",
      }
      for _, e in ipairs(exts) do
        if name:match("%." .. e .. "$") then
          return false
        end
      end

      local lines = vim.api.nvim_buf_line_count(bufnr)
      if lines == 0 or lines > 50000 then
        return false
      end

      local skip_ft = {
        git = true,
        gitcommit = true,
        gitrebase = true,
        gitconfig = true,
        help = true,
        man = true,
        qf = true,
        quickfix = true,
        terminal = true,
        toggleterm = true,
      }
      if skip_ft[ft] then
        return false
      end

      return true
    end

    -- Shared on_attach
    local function on_attach(client, bufnr)
      if not should_attach_lsp(bufnr) then
        -- Detach politely; don't override client.request
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(bufnr) then
            vim.lsp.buf_detach_client(bufnr, client.id)
          else
            client.stop()
          end
        end)
        return
      end
      -- your normal keymaps/etc here
    end

    local servers = {
      -- Requires `-cli-config` explicitly: arduino-language-server exits
      -- immediately with "Path to ArduinoCLI config file must be set" if
      -- it's not passed. Per-project board selection (FQBN) is read from a
      -- `sketch.yaml` file in the sketch folder, not passed here — generate
      -- one with: arduino-cli board attach -p <port> -b <fqbn> <sketch>.ino
      arduino_language_server = {
        cmd = {
          "arduino-language-server",
          "-cli-config",
          (os.getenv("HOME") or "") .. "/Library/Arduino15/arduino-cli.yaml",
        },
      },
      -- --header-insertion=iwyu + --all-scopes-completion: accepting a
      -- completion for a not-yet-included symbol (e.g. printf) auto-inserts
      -- the matching #include line ("auto library import").
      clangd = {
        cmd = {
          "clangd",
          "--background-index",
          "--clang-tidy",
          "--header-insertion=iwyu",
          "--all-scopes-completion",
          "--completion-style=detailed",
          "--cross-file-rename",
        },
      },
      cssls = {
        settings = {
          css = {
            validate = true,
            lint = { unknownAtRules = "ignore" },
          },
        },
      },
      emmet_ls = {
        filetypes = {
          "html",
          "css",
          "sass",
          "scss",
          "less",
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
          "vue",
          "svelte",
        },
      },
      eslint = {
        settings = { workingDirectory = { mode = "auto" } },
      },
      gopls = {
        cmd = { mason_bin("gopls") },
        filetypes = { "go", "gomod", "gowork", "gotmpl" },
        root_dir = util.root_pattern("go.work", "go.mod", ".git"),
        single_file_support = true,
        settings = {
          gopls = {
            analyses = { unusedparams = true },
            staticcheck = true,
            usePlaceholders = true,
            completeUnimported = true, -- accepting a completion for an unimported package adds the import
          },
        },
      },
      graphql = {
        filetypes = { "graphql", "gql", "typescript", "javascript", "typescriptreact", "javascriptreact" },
      },
      html = {
        filetypes = { "html" },
      },
      lua_ls = {
        settings = {
          Lua = {
            diagnostics = { globals = { "vim" } },
            workspace = {
              library = vim.api.nvim_get_runtime_file("", true),
              checkThirdParty = false,
            },
            telemetry = { enable = false },
            hint = { enable = false },
          },
        },
      },
      prismals = {
        filetypes = { "prisma" },
      },
      phpactor = {},
      pyright = {
        settings = {
          python = {
            analysis = {
              typeCheckingMode = "basic",
              autoImportCompletions = true,
            },
          },
        },
      },
      -- ruff: only used for `source.organizeImports` (sorting); diagnostics
      -- come from nvim-lint and types/auto-import from pyright.
      ruff = {
        filetypes = { "python" },
        init_options = { settings = { lint = { enable = false } } },
      },
      -- rust-analyzer: completion.autoimport adds `use` lines when accepting an
      -- unimported item; the "Import `X`" quick fix covers the rest. It has no
      -- organizeImports action (rustfmt sorts `use` on save via conform).
      rust_analyzer = {
        settings = {
          ["rust-analyzer"] = {
            completion = { autoimport = { enable = true } },
            imports = {
              granularity = { group = "module" },
              prefix = "self",
            },
            cargo = { allFeatures = true },
            check = { command = "clippy" },
          },
        },
      },
      svelte = {
        filetypes = { "svelte" },
      },
      tailwindcss = {
        filetypes = {
          "html",
          "css",
          "sass",
          "scss",
          "less",
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
          "vue",
          "svelte",
        },
        init_options = {
          userLanguages = {
            html = "html",
            css = "css",
            javascript = "javascript",
            typescript = "typescript",
            javascriptreact = "javascriptreact",
            typescriptreact = "typescriptreact",
            vue = "vue",
            svelte = "svelte",
          },
        },
      },
      -- vtsls - VSCode TypeScript Language Server (better support for moduleResolution: "bundler")
      vtsls = {
        filetypes = { "typescript", "typescriptreact", "javascript", "javascriptreact" },
        settings = {
          typescript = {
            inlayHints = {
              parameterNames = { enabled = "literals" },
              parameterTypes = { enabled = false },
              variableTypes = { enabled = false },
              propertyDeclarationTypes = { enabled = false },
              functionLikeReturnTypes = { enabled = false },
              enumMemberValues = { enabled = true },
            },
            suggest = {
              completeFunctionCalls = true,
              autoImports = true,
            },
            updateImportsOnFileMove = { enabled = "always" },
          },
          javascript = {
            inlayHints = {
              parameterNames = { enabled = "literals" },
              parameterTypes = { enabled = false },
              variableTypes = { enabled = false },
              propertyDeclarationTypes = { enabled = false },
              functionLikeReturnTypes = { enabled = false },
              enumMemberValues = { enabled = true },
            },
            suggest = {
              completeFunctionCalls = true,
              autoImports = true,
            },
            updateImportsOnFileMove = { enabled = "always" },
          },
          vtsls = {
            enableMoveToFileCodeAction = true,
            autoUseWorkspaceTsdk = true,
            experimental = {
              completion = {
                enableServerSideFuzzyMatch = true,
              },
            },
          },
        },
      },
      -- sqls = { settings = { sqls = { connections = { /* …your dbs… */ } } } }, -- optional
    }

    -- Set up all LSP servers with performance optimizations and error handling
    for name, cfg in pairs(servers) do
      local server_config = {
        capabilities = capabilities,
        on_attach = on_attach,
        flags = { debounce_text_changes = 150 },
      }

      -- Add settings if present
      if cfg.settings then
        server_config.settings = cfg.settings
      end

      -- Add filetypes if present
      if cfg.filetypes then
        server_config.filetypes = cfg.filetypes
      end

      -- Add init_options if present
      if cfg.init_options then
        server_config.init_options = cfg.init_options
      end

      -- Add cmd if present (override the server's default launch command)
      if cfg.cmd then
        server_config.cmd = cfg.cmd
      end

      -- Add root/single-file behavior if present
      if cfg.root_dir then
        server_config.root_dir = cfg.root_dir
      end

      if cfg.single_file_support ~= nil then
        server_config.single_file_support = cfg.single_file_support
      end

      lspconfig[name].setup(server_config)
    end

    -- Set up additional LSP servers that might not be in mason-lspconfig
    -- Only enabled when installed: they are not in mason's ensure_installed,
    -- and setup() with a missing binary errors on every buffer open.
    if vim.fn.executable("css-variables-language-server") == 1 then
      lspconfig.css_variables.setup({
        capabilities = capabilities,
      })
    end

    if vim.fn.executable("cssmodules-language-server") == 1 then
      lspconfig.cssmodules_ls.setup({
        capabilities = capabilities,
      })
    end

    -- LTeX+ grammar/spell checking for LaTeX (installed via mason as ltex-ls-plus).
    -- Change `language` (e.g. "es", "en-GB", "auto") to match your documents.
    vim.lsp.config("ltex_plus", {
      capabilities = capabilities,
      filetypes = { "tex", "plaintex", "bib" },
      -- ltex-ls-plus 18.x needs Java 21+; Homebrew's default `java` here is 17.
      cmd_env = vim.fn.isdirectory("/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home") == 1
          and { JAVA_HOME = "/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home" }
        or nil,
      settings = {
        ltex = {
          language = "en-US",
          additionalRules = { enablePickyRules = true },
        },
      },
    })

    -- Prolog: lsp_server pack for SWI-Prolog (not on mason). Only enabled when
    -- swipl is installed: `brew install swi-prolog`, then in swipl run
    -- `?- pack_install(lsp_server).`
    local function prolog_lsp_installed()
      vim.fn.system({ "swipl", "-g", "use_module(library(lsp_server))", "-t", "halt" })
      return vim.v.shell_error == 0
    end
    if vim.fn.executable("swipl") == 1 and prolog_lsp_installed() then
      lspconfig.prolog_ls.setup({ capabilities = capabilities })
    end

    -- NOTE: hover/signature borders are configured in noice.lua (views.hover).
    -- Wrapping vim.lsp.buf.hover here conflicts with Noice, which owns that function.

    -- Handle LSP errors gracefully
    vim.lsp.set_log_level("warn") -- Reduce log verbosity

    -- Add autocmd to handle LSP errors
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client then
          if client.name == "ruff" then
            client.server_capabilities.hoverProvider = false -- pyright owns hover
          end

          -- Import helpers (work with any server that offers the code action)
          local function code_action(kind)
            return function()
              vim.lsp.buf.code_action({ context = { only = { kind }, diagnostics = {} }, apply = true })
            end
          end
          local map_opts = function(desc)
            return { buffer = args.buf, desc = desc }
          end
          vim.keymap.set("n", "<leader>ci", code_action("source.addMissingImports"), map_opts("LSP: Add missing imports"))
          vim.keymap.set("n", "<leader>co", code_action("source.organizeImports"), map_opts("LSP: Organize imports"))

          -- Add error handling for this client
          client.notify("workspace/didChangeConfiguration", {
            settings = {
              -- Add any client-specific error handling settings here
            },
          })
        end
      end,
    })
  end,
}
