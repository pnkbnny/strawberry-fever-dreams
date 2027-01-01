-- Lets the plugin ber.virada photograph a workspace before it is left, to turn it like a page.
-- ber_virada is set by the plugin while it is on. Without it, or to or from a fullscreen window, switching is
-- immediate; with it, the switch happens here all the same, photo or no photo.
local queue = {}
local late, paused = 0, 0   -- photos missed in a row, and until when to stop waiting for them

local function fullscreen()
  local window = hl.get_active_window()
  return window and (window.fullscreen or 0) >= 2
end

local function switch()
  local all = queue
  queue = {}
  for _, each in ipairs(all) do
    if type(each) == "function" then each() else hl.dispatch(each) end
  end
end

-- The plugin calls this once the photo is on screen.
function ber_virou()
  late = 0
  switch()
  if fullscreen() then hl.dispatch(hl.dsp.event("ber-virar -")) end   -- no page over a game
end

-- `expression` is what the keybindings menu runs for the bind.
local function turning(action, expression, monitor_name)
  local function turn()
    local monitor = monitor_name and hl.get_monitor(monitor_name) or hl.get_active_monitor()
    queue[#queue + 1] = action
    if #queue > 1 then return end
    if not ber_virada or not monitor or os.time() < paused or fullscreen() then return switch() end
    hl.dispatch(hl.dsp.event("ber-virar " .. monitor.name))
    local mine = queue
    hl.timer(function()
      if queue ~= mine then return end
      late = late + 1
      if late >= 5 then late, paused = 0, os.time() + 60 end   -- the shell hangs: stop waiting for a while
      switch()
    end, { timeout = 200, type = "oneshot" })
  end
  o.bind_expressions[turn] = expression
  return turn
end

-- The bar and the keybindings menu go through these two as well.
local focus, move_window = o.workspaces.focus, o.workspaces.move_window
function o.workspaces.focus(slot, monitor_name)
  local action = focus(slot, monitor_name)
  return turning(action, o.bind_expressions[action], monitor_name)
end
function o.workspaces.move_window(slot, follow)
  local action = move_window(slot, follow)
  return follow == false and action or turning(action, o.bind_expressions[action])
end
function o.workspaces.turn(workspace)
  return turning(hl.dsp.focus({ workspace = workspace }), string.format("o.workspaces.turn(%q)", workspace))
end

for n = 1, 10 do
  o.rebind("SUPER + code:" .. (n + 9), "Switch to workspace " .. n, o.workspaces.focus(n))
  o.rebind("SUPER + SHIFT + code:" .. (n + 9), "Move window to workspace " .. n, o.workspaces.move_window(n))
end
o.rebind("SUPER + TAB", "Next workspace", o.workspaces.turn("m+1"))
o.rebind("SUPER + SHIFT + TAB", "Previous workspace", o.workspaces.turn("m-1"))
o.rebind("SUPER + CTRL + TAB", "Former workspace", o.workspaces.turn("previous_per_monitor"))
o.rebind("SUPER + mouse_down", "Scroll active workspace forward", o.workspaces.turn("m+1"))
o.rebind("SUPER + mouse_up", "Scroll active workspace backward", o.workspaces.turn("m-1"))

-- The pages move on their own; a fade on top would show both workspaces at once.
hl.layer_rule({ match = { namespace = "^ber-virada$" }, no_anim = true })
