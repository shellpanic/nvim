return {
   "akinsho/toggleterm.nvim",
   version = "*",
   cmd = { "ToggleTerm", "ToggleTermSendVisualSelection", "LazyGitToggle", "LazyDockerToggle" },
   config = function()
      require("toggleterm").setup({
         start_in_insert = false,
         float_opts = { border = "double" },
         title_pos = "center",
         on_open = function(term)
            local function paste_newline()
               local nl_paste = "\x1b[200~\n\x1b[201~"
               if term and term.job_id then
                  vim.fn.chansend(term.job_id, nl_paste)
               end
            end
            vim.keymap.set(
               "t",
               "<C-j>",
               paste_newline,
               { buffer = term.bufnr, silent = true, desc = "Insert newline (paste) in terminal" }
            )
         end,
      })

      local Terminal = require("toggleterm.terminal").Terminal

      -- Show "git"/"docker" in the tabline. Renaming can fail (e.g. a stale buffer
      -- still owns the name), which must never break opening the TUI.
      local function name_tab(term, name)
         pcall(vim.api.nvim_buf_call, term.bufnr, function()
            vim.cmd("silent noautocmd file term://" .. name)
         end)
      end

      -- Repository root of the current buffer, else Neovim's cwd. Replaces
      -- toggleterm's `dir = "git_dir"`, which shells out to git and only recognises
      -- an English "fatal:" reply: with a German git ("Schwerwiegend: ...") outside
      -- a repository the error text itself became the terminal's working directory
      -- and termopen failed with E475 "expected valid directory".
      local function git_root()
         local name = vim.api.nvim_buf_get_name(0)
         local start = (vim.bo.buftype == "" and name ~= "") and vim.fs.dirname(name) or vim.fn.getcwd()
         local root = vim.fs.root(start, ".git")
         if root and vim.fn.isdirectory(root) == 1 then
            return root
         end
         return vim.fn.getcwd()
      end

      -- Full-screen TUIs get their own fixed slot. `hidden` keeps them out of the
      -- numbered shell terminals: without it lazygit became terminal 1, so `-tt`
      -- and `-tb` reopened lazygit (and `-tb` even moved it into a bottom split).
      local function tui(opts)
         return Terminal:new({
            cmd = opts.cmd,
            count = opts.count,
            hidden = true,
            direction = "tab",
            display_name = opts.name,
            on_open = function(t)
               name_tab(t, opts.name)
               vim.cmd("startinsert!")
               vim.keymap.set("n", "q", function()
                  t:close()
               end, { buffer = t.bufnr, silent = true, desc = "Close " .. opts.cmd })
            end,
         })
      end

      -- Open the TUI, jump to it when it is open in another tab/window, and only
      -- close it when it is the window you are already in. `resolve_dir` picks the
      -- working directory when the TUI is (re)started; a running one keeps its own.
      local function toggle_or_focus(term, resolve_dir)
         if term:is_open() and vim.api.nvim_get_current_win() ~= term.window then
            vim.api.nvim_set_current_win(term.window)
            vim.cmd("startinsert!")
            return
         end
         if resolve_dir and not (term.bufnr and vim.api.nvim_buf_is_valid(term.bufnr)) then
            term.dir = resolve_dir()
         end
         term:toggle()
      end

      local lazygit = tui({ cmd = "lazygit", name = "git", count = 101 })
      local lazydocker = tui({ cmd = "lazydocker", name = "docker", count = 102 })

      -- user commands so mappings can live in domain keymaps
      vim.api.nvim_create_user_command("LazyGitToggle", function()
         toggle_or_focus(lazygit, git_root)
      end, { force = true })
      vim.api.nvim_create_user_command("LazyDockerToggle", function()
         toggle_or_focus(lazydocker)
      end, { force = true })
   end,
}
