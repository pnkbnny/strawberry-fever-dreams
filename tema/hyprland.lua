local chrome = { colors = { "rgb(22121a)", "rgb(bfbdbe)", "rgb(ffffff)", "rgb(f2afce)", "rgb(ffffff)", "rgb(bfbdbe)", "rgb(22121a)" }, angle = 45 }
local dull_chrome = { colors = { "rgb(22121a)", "rgb(645b61)", "rgb(22121a)" }, angle = 45 }

hl.config({
  general = {
    border_size = 3,
    col = { active_border = chrome, inactive_border = dull_chrome },
  },
  group = {
    col = { border_active = chrome, border_inactive = dull_chrome },
  },
  decoration = {
    shadow = {
      enabled = true,
      range = 14,
      render_power = 3,
      color = "rgba(f2afce55)",
      color_inactive = "rgba(00000088)",
    },
  },
})

-- Kit: the menu font and the cursor, for whatever starts after login.
hl.env("OMARCHY_MENU_FONT", "New Rocker")
hl.env("XCURSOR_THEME", "Strawberry")
hl.env("XCURSOR_SIZE", "36")
hl.env("HYPRCURSOR_SIZE", "36")
