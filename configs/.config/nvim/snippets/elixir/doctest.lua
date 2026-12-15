-- Resolve enclosing module name (handles nested defmodules via Treesitter, with regex fallback)
local function get_module_name()
  local ok, node = pcall(vim.treesitter.get_node)
  if ok and node then
    local parts = {}
    local cur = node
    while cur do
      if cur:type() == 'call' then
        local target = cur:field('target')[1] or cur:child(0)
        if target and vim.treesitter.get_node_text(target, 0) == 'defmodule' then
          for child in cur:iter_children() do
            if child:type() == 'arguments' then
              local mod_node = child:named_child(0)
              if mod_node then
                table.insert(parts, 1, vim.treesitter.get_node_text(mod_node, 0))
              end
              break
            end
          end
        end
      end
      cur = cur:parent()
    end
    if #parts > 0 then
      return table.concat(parts, '.')
    end
  end

  local row = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(0, 0, row, false)
  for idx = #lines, 1, -1 do
    local mod = lines[idx]:match('^%s*defmodule%s+([%w%.]+)')
    if mod then
      return mod
    end
  end
  return ''
end

-- Peek a few lines below for `def foo(...)` if it already exists
local function get_next_def()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(0, row, row + 8, false)
  for _, line in ipairs(lines) do
    if line:match('^%s*$') or line:match('^%s*#') or line:match('^%s*@') then
      -- skip blank lines, comments, and @spec/@impl attributes
    else
      local name, args = line:match('^%s*def%s+([%w_?!]+)(%b())')
      if name then
        return name .. args
      end
      local zero_arity = line:match('^%s*def%s+([%w_?!]+)%s+do')
      if zero_arity then
        return zero_arity .. '()'
      end
      break
    end
  end
  return nil
end

-- Compute extra spaces needed so `iex>` sits 4 spaces deeper than its enclosing @doc/@moduledoc """
local function iex_padding()
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local lines = vim.api.nvim_buf_get_lines(0, 0, row, false)
  local cur_line = lines[#lines] or ''
  local cur_indent = #(cur_line:match('^(%s*)') or '')

  for idx = #lines - 1, 1, -1 do
    local indent = lines[idx]:match('^(%s*)@%w*doc%s+"""')
    if indent then
      local extra = (#indent + 4) - cur_indent
      return string.rep(' ', math.max(0, extra))
    end
  end
  return ''
end

local function doctest_call(_, _)
  local mod = get_module_name()
  local fn_call = get_next_def() or 'func()'
  local prefix = mod ~= '' and (mod .. '.') or ''
  return sn(nil, {
    i(1, prefix),
    i(2, fn_call),
  })
end

local function expected_node(jump_index)
  return c(jump_index, {
    i(1, 'expected'),
    sn(nil, { t('** ('), i(1, 'ArgumentError'), t(') '), i(2, 'message') }),
  })
end

local function iex_block(_, _)
  local pad = iex_padding()
  return sn(nil, {
    t(pad .. 'iex> '),
    d(1, doctest_call, {}),
    t({ '', pad }),
    expected_node(2),
  })
end

return {
  s({ trig = 'doctest', desc = '@doc block with Elixir doctest' }, {
    t({ '@doc """', '' }),
    i(1, 'Description.'),
    t({ '', '', '## Examples', '', '    iex> ' }),
    d(2, doctest_call, {}),
    t({ '', '    ' }),
    expected_node(3),
    t({ '', '', '"""' }),
    i(0),
  }),

  s({ trig = 'moduledoctest', desc = '@moduledoc block with Elixir doctest' }, {
    t({ '@moduledoc """', '' }),
    i(1, 'Description.'),
    t({ '', '', '## Examples', '', '    iex> ' }),
    d(2, doctest_call, {}),
    t({ '', '    ' }),
    expected_node(3),
    t({ '', '', '"""' }),
    i(0),
  }),

  s({ trig = 'iex', desc = 'Add an iex> doctest example' }, {
    d(1, iex_block, {}),
    i(0),
  }),
}
