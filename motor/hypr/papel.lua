-- Tells the paper (plugin ber.papel) which parts of the screen belong to the
-- interface: the bar, and the windows Omarchy itself treats as part of the
-- desktop (tag "transparent-window": terminals, Folio, Omawrite), minus whatever
-- is in front of them.
local sent, seen, still = {}, {}, {}

function papel_again() sent = {} end

-- What is left of the pieces once the box b is cut out of them.
local function cut(pieces, b)
  local out = {}
  for _, p in ipairs(pieces) do
    local x1, y1 = math.max(p.x, b.x), math.max(p.y, b.y)
    local x2, y2 = math.min(p.x + p.w, b.x + b.w), math.min(p.y + p.h, b.y + b.h)
    if x1 >= x2 or y1 >= y2 then
      out[#out + 1] = p
    else
      for _, q in ipairs({
        { x = p.x, y = p.y, w = p.w, h = y1 - p.y },
        { x = p.x, y = y2, w = p.w, h = p.y + p.h - y2 },
        { x = p.x, y = y1, w = x1 - p.x, h = y2 - y1 },
        { x = x2, y = y1, w = p.x + p.w - x2, h = y2 - y1 },
      }) do
        if q.w > 0 and q.h > 0 then out[#out + 1] = q end
      end
    end
  end
  return out
end

-- Higher is nearer the eye. Windows of equal rank are listed back to front.
local function rank(w)
  return (w.workspace and w.workspace.special and 8 or 0) + ((w.fullscreen or 0) > 0 and 4 or 0)
    + (w.pinned and 2 or 0) + (w.floating and 1 or 0)
end

local function piece(m, p, ox, oy)
  return string.format(" %d,%d,%d,%d,%d,%d", p.x - m.x, p.y - m.y, p.w, p.h, ox - m.x, oy - m.y)
end

hl.timer(function()
  local windows = {}
  for i, w in ipairs(hl.get_windows()) do
    if w.mapped and w.visible and not w.hidden and w.monitor then
      windows[#windows + 1] = { i = i, rank = rank(w), paper = o.has_tag(w, "transparent-window"), monitor = w.monitor.name,
        x = w.at.x, y = w.at.y, w = w.size.x, h = w.size.y }
    end
  end
  table.sort(windows, function(a, b) return a.rank < b.rank or (a.rank == b.rank and a.i < b.i) end)

  local bars = {}
  for _, l in ipairs(hl.get_layers({ namespace = "omarchy-bar" })) do
    if l.mapped and l.monitor then bars[l.monitor.name] = l end
  end

  for _, m in ipairs(hl.get_monitors()) do
    local bar, list = "", {}
    local b = bars[m.name]
    if b then bar = piece(m, b, b.x, b.y) end
    for i, w in ipairs(windows) do
      if w.paper and w.monitor == m.name then
        local left = { w }
        for j = i + 1, #windows do
          local f = windows[j]
          left = cut(left, { x = f.x - 3, y = f.y - 3, w = f.w + 6, h = f.h + 6 })
        end
        for _, p in ipairs(left) do list[#list + 1] = piece(m, p, w.x, w.y) end
      end
    end
    local all = bar .. table.concat(list)
    -- While windows slide the paper stays off them, and comes back once they rest.
    still[m.name] = all == seen[m.name] and (still[m.name] or 0) + 1 or 0
    seen[m.name] = all
    local want = still[m.name] >= 5 and all or (all == sent[m.name] and all) or bar
    if want ~= sent[m.name] then
      sent[m.name] = want
      hl.dispatch(hl.dsp.event("ber-papel " .. m.name .. want))
    end
  end
end, { timeout = 80, type = "repeat" })
