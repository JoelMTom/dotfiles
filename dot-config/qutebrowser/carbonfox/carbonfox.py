# Carbonfox (Nightfox Oxocarbon) theme for qutebrowser

# Installation:
# 1. Save this file to ~/.qutebrowser/tokyonight.py
# 2. Add this line to your qutebrowser config.py:
#    config.source('~/.qutebrowser/tokyonight.py')
# 3. Restart qutebrowser or run :config-source

# Carbonfox palette (from EdenEast/nightfox.nvim)
bg = "#161616"
bg_dark = "#0c0c0c"
bg_highlight = "#252525"
bg_popup = "#161616"
bg_statusline = "#0c0c0c"
bg_visual = "#2a2a2a"
black = "#282828"
blue = "#78a9ff"
border = "#161616"
border_highlight = "#33b1ff"
cyan = "#33b1ff"
dark3 = "#535353"
dark5 = "#7b7c7e"
error = "#ee5396"
fg = "#f2f4f8"
fg_gutter = "#353535"
green = "#25be6a"
green1 = "#3ddbd9"
info = "#3ddbd9"
magenta = "#be95ff"
orange = "#3ddbd9"
purple = "#be95ff"
warning = "#08bdba"
yellow = "#08bdba"

# Qutebrowser color settings
# Completion menu
c.colors.completion.fg = fg
c.colors.completion.odd.bg = bg_dark
c.colors.completion.even.bg = bg
c.colors.completion.category.fg = blue
c.colors.completion.category.bg = bg_dark
c.colors.completion.category.border.top = bg_dark
c.colors.completion.category.border.bottom = bg_dark
c.colors.completion.item.selected.fg = fg
c.colors.completion.item.selected.bg = bg_visual
c.colors.completion.item.selected.border.top = bg_visual
c.colors.completion.item.selected.border.bottom = bg_visual
c.colors.completion.item.selected.match.fg = orange
c.colors.completion.match.fg = orange
c.colors.completion.scrollbar.fg = fg_gutter
c.colors.completion.scrollbar.bg = bg_dark

# Context menu
c.colors.contextmenu.disabled.bg = bg_dark
c.colors.contextmenu.disabled.fg = dark5
c.colors.contextmenu.menu.bg = bg_popup
c.colors.contextmenu.menu.fg = fg
c.colors.contextmenu.selected.bg = bg_visual
c.colors.contextmenu.selected.fg = fg

# Downloads
c.colors.downloads.bar.bg = bg_statusline
c.colors.downloads.start.fg = bg
c.colors.downloads.start.bg = blue
c.colors.downloads.stop.fg = bg
c.colors.downloads.stop.bg = green
c.colors.downloads.error.fg = error

# Hints
c.colors.hints.fg = bg
c.colors.hints.bg = yellow
c.colors.hints.match.fg = green

# Keyhint widget
c.colors.keyhint.fg = fg
c.colors.keyhint.suffix.fg = yellow
c.colors.keyhint.bg = bg_popup

# Messages
c.colors.messages.error.fg = error
c.colors.messages.error.bg = bg
c.colors.messages.error.border = error
c.colors.messages.warning.fg = warning
c.colors.messages.warning.bg = bg
c.colors.messages.warning.border = warning
c.colors.messages.info.fg = info
c.colors.messages.info.bg = bg
c.colors.messages.info.border = info

# Prompts
c.colors.prompts.fg = fg
c.colors.prompts.border = border_highlight
c.colors.prompts.bg = bg_popup
c.colors.prompts.selected.bg = bg_visual
c.colors.prompts.selected.fg = fg

# Statusbar
c.colors.statusbar.normal.fg = blue
c.colors.statusbar.normal.bg = bg_statusline
c.colors.statusbar.insert.fg = green  
c.colors.statusbar.insert.bg = bg_highlight  
c.colors.statusbar.passthrough.fg = blue
c.colors.statusbar.passthrough.bg = bg_highlight
c.colors.statusbar.private.fg = purple
c.colors.statusbar.private.bg = bg_highlight
c.colors.statusbar.command.fg = fg
c.colors.statusbar.command.bg = bg_statusline
c.colors.statusbar.command.private.fg = purple
c.colors.statusbar.command.private.bg = bg_highlight
c.colors.statusbar.caret.fg = magenta
c.colors.statusbar.caret.bg = bg_highlight
c.colors.statusbar.caret.selection.fg = cyan
c.colors.statusbar.caret.selection.bg = bg_highlight
c.colors.statusbar.progress.bg = blue
c.colors.statusbar.url.fg = fg
c.colors.statusbar.url.error.fg = error
c.colors.statusbar.url.hover.fg = cyan
c.colors.statusbar.url.success.http.fg = orange
c.colors.statusbar.url.success.https.fg = green1
c.colors.statusbar.url.warn.fg = warning

# Tabs
c.colors.tabs.bar.bg = black
c.colors.tabs.indicator.start = blue
c.colors.tabs.indicator.stop = green
c.colors.tabs.indicator.error = error
c.colors.tabs.odd.fg = dark3
c.colors.tabs.odd.bg = bg_highlight
c.colors.tabs.even.fg = dark3
c.colors.tabs.even.bg = bg_highlight
c.colors.tabs.pinned.even.bg = bg_highlight
c.colors.tabs.pinned.even.fg = dark3
c.colors.tabs.pinned.odd.bg = bg_highlight
c.colors.tabs.pinned.odd.fg = dark3
c.colors.tabs.pinned.selected.even.fg = bg
c.colors.tabs.pinned.selected.even.bg = magenta
c.colors.tabs.pinned.selected.odd.fg = bg
c.colors.tabs.pinned.selected.odd.bg = magenta
c.colors.tabs.selected.odd.fg = bg
c.colors.tabs.selected.odd.bg = magenta
c.colors.tabs.selected.even.fg = bg
c.colors.tabs.selected.even.bg = magenta

# Tooltips
c.colors.tooltip.bg = bg_popup
c.colors.tooltip.fg = fg
