-- Tells the particles (plugin ber.particulas) when a window on screen changes
-- place or size. Hyprland has no event for that, so positions are compared.
local last = {}
local seen = ""

hl.timer(function()
  local now = {}
  for _, w in ipairs(hl.get_windows()) do
    if w.mapped and w.monitor then
      local place = string.format("%d %d %d %d", w.at.x, w.at.y, w.size.x, w.size.y)
      now[w.address] = place
      if last[w.address] and last[w.address] ~= place and w.visible and w.fullscreen ~= 2 then
        hl.dispatch(hl.dsp.event("ber-moveu " .. w.address .. " " .. w.monitor.name .. " " .. place))
      end
    end
  end
  last = now
  -- ber_olhos is set by the plugin while an eye that follows the mouse is showing.
  if ber_olhos then
    local c = hl.get_cursor_pos()
    local at = string.format("%d %d", c.x, c.y)
    if at ~= seen then hl.dispatch(hl.dsp.event("ber-olhos " .. at)) end
    seen = at
  end
end, { timeout = 100, type = "repeat" })
