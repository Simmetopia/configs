vim.pack.add({
  'https://github.com/rafamadriz/friendly-snippets',
  'https://github.com/tpope/vim-dadbod',
  'https://github.com/kristijanhusak/vim-dadbod-completion',
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1.x') },
})


require('blink.cmp').setup({
  fuzzy = { implementation = "rust" },
  -- Route the snippets source and expand/jump through LuaSnip, so snippets
  -- written in snippets/<filetype>/ show up in the menu. friendly-snippets is
  -- still picked up, via LuaSnip's own from_vscode loader.
  snippets = { preset = 'luasnip' },

  -- <C-n> opens the menu when it is closed, then cycles the selection as usual.
  keymap = {
    preset = 'default',
    ['<C-n>'] = {
      function(cmp)
        if cmp.is_menu_visible() then return false end
        return cmp.show()
      end,
      'select_next',
      'fallback',
    },
  },

  sources = {
    default = { "lazydev", "lsp", "path", "snippets", "buffer" },
    per_filetype = {
      sql = { "snippets", "dadbod", "buffer" },
      mysql = { "snippets", "dadbod", "buffer" },
      plsql = { "snippets", "dadbod", "buffer" },
    },
    providers = {
      lsp = {
        -- Start showing LSP items after a single character, but let a manual
        -- show (e.g. <C-n>) open the menu on an empty/partial keyword.
        min_keyword_length = function(ctx)
          return ctx.trigger.initial_kind == 'manual' and 0 or 1
        end,
        -- Always rank LSP results above the other sources.
        score_offset = 200,
      },
      dadbod = {
        name = "Dadbod",
        module = "vim_dadbod_completion.blink",
      },
      lazydev = {
        name = "LazyDev",
        module = "lazydev.integrations.blink",
        score_offset = 100,
      },
    },
  },
})
