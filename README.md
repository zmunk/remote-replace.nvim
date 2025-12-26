# remote-replace.nvim

Replace text at one location with text from another location.

## Installation

```lua
{
  'zmunk/remote-replace.nvim',
  opts = {
    mappings = {
      operator = "gP",
      execute_visual = "<CR>",
    },
  },
}
```

## Usage

1. Select the text you want to replace
2. Press `gP`
3. Navigate and select the replacement text
4. Press `<CR>`

See `:help remote-replace` for full documentation.
