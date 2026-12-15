-- Neovim Pi AI integration setup.
-- Machine/work-specific profiles live in the gitignored `lua/ai_local.lua` module.
local ok, local_opts = pcall(require, 'ai_local')
if ok and type(local_opts) == 'table' then
  require('ai').setup(local_opts)
  return
end

require('ai').setup({
  active_profile = 'default',
  profiles = {
    default = {
      agent_dir = vim.fn.expand('~/.local/share/pi-nvim/default'),
      models_file = vim.fn.expand('~/.pi/agent/models.json'),
      models = {
        chat = { provider = 'openai', id = 'gpt-5', thinking = 'high' },
        cheap = { provider = 'openai', id = 'gpt-5-mini', thinking = 'medium' },
        expensive = { provider = 'anthropic', id = 'claude-opus', thinking = 'medium' },
      },
    },
  },
  mappings = { project = '<leader>aip', chat = '<leader>aic', help = '<leader>aih' },
  help = { role = 'cheap', bang_role = 'expensive' },
  comments = { prompt_role = 'cheap' },
  chat = { role = 'cheap' },
})
