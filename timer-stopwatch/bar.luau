--!nonstrict
local mode = "TIMER"
local status = "IDLE"
local display = "00:00"
local isVertical = false
local hasTooltip = false

local function render()
  if status == "IDLE" then
    barWidget.render(ui.row({}, {}))
    if hasTooltip then
      barWidget.clearTooltip()
      hasTooltip = false
    end
    return
  end
  local glyph = mode == "TIMER" and "hourglass" or "stopwatch"
  local color = status == "ALARM" and "error" or nil
  local text = status == "PAUSED" and (display .. " ⏸") or display
  if isVertical then
    barWidget.render(ui.row({ align = "center" }, { ui.glyph({ name = glyph, color = color }) }))
    barWidget.setTooltip(text)
    hasTooltip = true
    return
  end
  barWidget.render(ui.row({ gap = 6, align = "center" }, {
    ui.glyph({ name = glyph, color = color }),
    ui.label({ text = text, color = color }),
  }))
  barWidget.setTooltip(status == "ALARM" and "Timer complete" or (mode == "TIMER" and "Countdown" or "Stopwatch"))
  hasTooltip = true
end

function update()
  noctalia.setUpdateInterval(1000)
  isVertical = barWidget.isVertical()
  render()
end

noctalia.state.watch("ts.mode", function(v) mode = v; render() end)
noctalia.state.watch("ts.status", function(v) status = v; render() end)
noctalia.state.watch("ts.display", function(v) display = v; render() end)

function onClick()
  noctalia.togglePanel("local/timer-stopwatch:panel")
end

function onRightClick()
  if status == "ALARM" then noctalia.state.set("ts.command", "dismiss")
  elseif status ~= "IDLE" then noctalia.state.set("ts.command", "toggle") end
end

function onMiddleClick()
  noctalia.state.set("ts.command", "clear")
end
