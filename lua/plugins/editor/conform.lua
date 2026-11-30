return {
   "stevearc/conform.nvim",
   event = { "BufReadPre", "BufNewFile" },
   cmd = { "ConformFormat", "FormatDisable", "FormatEnable" },
   config = function()
      local devtools = require("devtools")
      local conform = require("conform")
      local timeout_ms = 2000
      local function markdown_formatters(bufnr)
         if devtools.find_project_config("prettier", vim.api.nvim_buf_get_name(bufnr)) then
            return { "prettier" }
         end
         return { "markdownlint" }
      end
      -- Prettier on save is opt-in inside a repository: only with the project's own prettier config. A repo
      -- formatted some other way (or not at all) would otherwise be rewritten on every save. Outside a
      -- repository the devtools default (prettier.json) applies. :ConformFormat always formats.
      local function prettier_on_save(bufnr)
         local name = vim.api.nvim_buf_get_name(bufnr)
         return devtools.find_project_config("prettier", name) ~= nil or vim.fs.root(bufnr, ".git") == nil
      end
      local formatters_by_ft = {
         javascript = { "prettier" },
         typescript = { "prettier" },
         javascriptreact = { "prettier" },
         typescriptreact = { "prettier" },
         svelte = { "prettier" },
         css = { "prettier" },
         html = { "prettier" },
         json = { "prettier" },
         -- markdownlint --fix applies the linter's own rules; prettier only where the project configures it
         -- (prettier pads every table column, which bloats diffs of long tables)
         markdown = markdown_formatters,
         ["markdown.mdx"] = markdown_formatters,
         graphql = { "prettier" },
         python = { "isort", "black" },
         lua = { "stylua" },
         toml = { "taplo" },
         rust = { "rustfmt" },
         dart = { "dcm" },
         bash = { "shfmt" },
         sh = { "shfmt" },
         zsh = { "beautysh" },
         yaml = { "yamlfmt" },
         vue = { "prettier" },
         ["_"] = { "trim_whitespace" },
      }
      conform.setup({
         formatters_by_ft = formatters_by_ft,
         format_on_save = function(bufnr)
            if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
               return nil
            end
            local configured = formatters_by_ft[vim.bo[bufnr].filetype]
            local uses_prettier = type(configured) == "table" and vim.tbl_contains(configured, "prettier")
            if uses_prettier and not prettier_on_save(bufnr) then
               return nil -- no LSP fallback either: vtsls would reformat just the same
            end
            return { lsp_format = "fallback", async = false, timeout_ms = timeout_ms }
         end,
         log_level = vim.log.levels.ERROR,
         notify_on_error = true,
         formatters = {
            prettier = {
               prepend_args = function(_, ctx)
                  if devtools.find_project_config("prettier", ctx.filename) then
                     return {}
                  end
                  local config = devtools.existing_path("prettier.json")
                  return config and { "--config", config } or {}
               end,
            },
            markdownlint = {
               prepend_args = function(_, ctx)
                  local config = devtools.find_project_config("markdownlint", ctx.filename)
                     or devtools.existing_path("markdownlint.yaml")
                  return config and { "--config", config } or {}
               end,
            },
            yamlfmt = {
               prepend_args = function(_, ctx)
                  local config = devtools.find_project_config("yamlfmt", ctx.filename)
                     or devtools.existing_path("yamlfmt.yaml")
                  return config and { "-conf", config } or {}
               end,
            },
            stylua = {
               prepend_args = function(_, ctx)
                  if devtools.find_project_config("stylua", ctx.filename) then
                     return {}
                  end
                  local config = devtools.existing_path("stylua.toml")
                  return config and { "--config-path", config } or {}
               end,
            },
         },
      })
      vim.api.nvim_create_user_command("ConformFormat", function(opts)
         local range = nil
         if opts.range ~= 0 then
            range = {
               start = { opts.line1, 0 },
               ["end"] = { opts.line2, #vim.fn.getline(opts.line2) },
            }
         end
         conform.format({ lsp_format = "fallback", async = false, timeout_ms = timeout_ms, range = range })
      end, { range = true })
      vim.api.nvim_create_user_command("FormatDisable", function(opts)
         if opts.bang then
            vim.b.disable_autoformat = true
         else
            vim.g.disable_autoformat = true
         end
      end, { bang = true, desc = "Disable format on save (! = this buffer only)" })
      vim.api.nvim_create_user_command("FormatEnable", function()
         vim.b.disable_autoformat = false
         vim.g.disable_autoformat = false
      end, { desc = "Enable format on save again" })
   end,
}
