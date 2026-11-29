--!nonstrict
-- The service owns every session transition and timestamp. This panel only
-- formats those timestamps for display and keeps the editable timer draft.
local mode = "TIMER"
local status = "IDLE"
local durationMs = 0
local remainingMs = 0
local elapsedMs = 0
local segmentStartMs = 0
local accumulatedMs = 0
local deadlineMs = 0
local hours, minutes, seconds = 0, 0, 0
local editingUnit = nil
local editingOriginal = 0
local inputRevision = { hours = 0, minutes = 0, seconds = 0 }
local lastFrameDisplay = ""
local render
local adjustUnit
local isPendingDuration
local beginEdit

local function send(command)
  noctalia.state.set("ts.command", command)
end

local function clampInt(value, maxValue)
  return math.floor(math.clamp(value, 0, maxValue))
end

local function draftSeconds()
  return hours * 3600 + minutes * 60 + seconds
end

local function loadDraft(ms)
  local total = math.max(0, math.floor((ms or 0) / 1000))
  hours = total // 3600
  minutes = (total // 60) % 60
  seconds = total % 60
  editingUnit = nil
  inputRevision.hours += 1
  inputRevision.minutes += 1
  inputRevision.seconds += 1
end

local function valueFor(unit)
  if unit == "hours" then return hours end
  if unit == "minutes" then return minutes end
  return seconds
end

local function setValue(unit, value)
  if unit == "hours" then hours = value
  elseif unit == "minutes" then minutes = value
  else seconds = value end
end

local function valueMax(unit)
  return unit == "hours" and 999999 or 59
end

local function editValue(text, unit)
  local parsed = tonumber(text)
  if not parsed or parsed ~= parsed then parsed = 0 end
  setValue(unit, clampInt(parsed, valueMax(unit)))
end

local function formattedValue(unit)
  return string.format("%02d", valueFor(unit))
end

local function formatDuration(ms, countdown)
  ms = math.max(0, ms)
  local centiseconds = math.floor((ms + (countdown and 9 or 0)) / 10)
  local cs = centiseconds % 100
  local totalSeconds = centiseconds // 100
  local sec = totalSeconds % 60
  local mins = (totalSeconds // 60) % 60
  local hrs = totalSeconds // 3600
  if hrs > 0 then return string.format("%d:%02d:%02d.%02d", hrs, mins, sec, cs) end
  return string.format("%02d:%02d.%02d", mins, sec, cs)
end

local function currentDisplay()
  if mode == "TIMER" then
    if status == "IDLE" then return formatDuration(draftSeconds() * 1000, true) end
    if status == "RUNNING" then return formatDuration(deadlineMs - noctalia.nowMs(), true) end
    return formatDuration(remainingMs, true)
  end
  if status == "RUNNING" then
    return formatDuration(accumulatedMs + math.max(0, noctalia.nowMs() - segmentStartMs), false)
  end
  return formatDuration(elapsedMs, false)
end

local function button(text, variant, callback, options)
  options = options or {}
  return ui.button({
    text = text,
    variant = variant,
    controlSize = "sm",
    width = options.width,
    height = options.height,
    fontSize = options.fontSize,
    glyph = options.glyph,
    glyphSize = options.glyphSize,
    contentAlign = options.contentAlign,
    tooltip = options.tooltip,
    onClick = callback,
    enabled = options.enabled ~= false,
  })
end

local function arrow(glyph, unit, delta, enabled)
  return ui.button({
    glyph = glyph,
    glyphSize = 13,
    variant = "ghost",
    controlSize = "sm",
    width = 36,
    height = 24,
    enabled = enabled,
    onClick = function() adjustUnit(unit, delta) end,
  })
end

local function unitValue(unit, width)
  if editingUnit == unit then
    return ui.input({
      key = "duration-edit-" .. unit .. "-" .. inputRevision[unit],
      value = formattedValue(unit),
      width = width,
      height = 32,
      fontSize = 19,
      controlSize = "sm",
      frameVisible = false,
      focus = true,
      onChange = function(text)
        editValue(text, unit)
        render()
      end,
      onSubmit = "onEditSubmit",
    })
  end
  return ui.button({
    key = "duration-value-" .. unit,
    text = formattedValue(unit),
    variant = editingUnit == unit and "primary" or "ghost",
    controlSize = "sm",
    width = width,
    height = 32,
    fontSize = 19,
    contentAlign = "center",
    onClick = function() beginEdit(unit) end,
  })
end

local function durationEditor()
  local fieldWidth, colonWidth = 84, 18
  local gap = 2
  local function fieldColumn(unit, label)
    local value = valueFor(unit)
    return ui.column({
      width = fieldWidth,
      gap = gap,
      align = "center",
      justify = "center",
    }, {
      arrow("chevron-up", unit, 1, value < valueMax(unit)),
      unitValue(unit, fieldWidth),
      arrow("chevron-down", unit, -1, value > 0),
      ui.label({
        text = label,
        width = fieldWidth,
        height = 14,
        fontSize = 10,
        color = "secondary",
        textAlign = "center",
        baseline = "inkCentered",
      }),
    })
  end
  local function colonColumn()
    return ui.column({
      width = colonWidth,
      gap = gap,
      align = "center",
      justify = "center",
    }, {
      ui.label({ text = "", width = colonWidth, height = 24 }),
      ui.label({
        text = "∶",
        width = colonWidth,
        height = 32,
        fontSize = 19,
        color = "secondary",
        textAlign = "center",
        baseline = "inkCentered",
      }),
      ui.label({ text = "", width = colonWidth, height = 24 }),
      ui.label({ text = "", width = colonWidth, height = 14 }),
    })
  end
  return ui.row({
    width = 312,
    gap = 0,
    padding = 6,
    radius = 12,
    border = "outline_variant",
    borderWidth = 1,
    fill = "surface_container",
    justify = "center",
    align = "center",
  }, {
    fieldColumn("hours", "HOURS"),
    colonColumn(),
    fieldColumn("minutes", "MIN"),
    colonColumn(),
    fieldColumn("seconds", "SEC"),
  })
end

local function actionsRow(items)
  return ui.row({ gap = 6, justify = "center", align = "center" }, items)
end

render = function()
  local timerMode = mode == "TIMER"
  local active = status ~= "IDLE"
  local children = {
    ui.row({ gap = 6, paddingV = 3, justify = "center", align = "center" }, {
      button("Timer", mode == "TIMER" and "primary" or "ghost", "onTimerMode", { enabled = not active }),
      button("Stopwatch", mode == "STOPWATCH" and "primary" or "ghost", "onStopwatchMode", { enabled = not active }),
    }),
    ui.label({
      text = timerMode and "Countdown timer" or "Stopwatch",
      fontSize = 18,
      fontWeight = "bold",
      color = "primary",
      textAlign = "center",
    }),
    ui.label({
      text = currentDisplay(),
      fontSize = 38,
      fontWeight = "bold",
      color = status == "ALARM" and "error" or "primary",
      textAlign = "center",
    }),
  }

  if timerMode then
    table.insert(children, durationEditor())
  end

  local primaryActions = {}
  if status == "IDLE" then
    table.insert(primaryActions, button("Start", "primary", "onStart"))
  elseif status == "ALARM" then
    table.insert(primaryActions, button("Dismiss alarm", "primary", "onDismiss"))
    table.insert(primaryActions, button("Reset", "secondary", "onReset"))
    table.insert(primaryActions, button("Clear", "ghost", "onClear"))
  else
    table.insert(primaryActions, button(status == "RUNNING" and "Pause" or "Resume", "primary", "onToggle"))
    table.insert(primaryActions, button("Reset", "secondary", "onReset"))
    table.insert(primaryActions, button("Clear", "ghost", "onClear"))
  end
  if timerMode and active and status ~= "ALARM" and isPendingDuration() then
    table.insert(primaryActions, button("Apply", "secondary", "onApply"))
  end

  table.insert(children, actionsRow(primaryActions))

  panel.render(ui.column({ gap = 7, padding = 12, align = "center", justify = "center" }, children))
  lastFrameDisplay = currentDisplay()
end

beginEdit = function(unit)
  if mode ~= "TIMER" then return end
  editingUnit = unit
  editingOriginal = valueFor(unit)
  render()
end

function onOpen()
  mode = noctalia.state.get("ts.mode") or "TIMER"
  status = noctalia.state.get("ts.status") or "IDLE"
  durationMs = noctalia.state.get("ts.durationMs") or 0
  remainingMs = noctalia.state.get("ts.remainingMs") or 0
  elapsedMs = noctalia.state.get("ts.elapsedMs") or 0
  segmentStartMs = noctalia.state.get("ts.segmentStartMs") or 0
  accumulatedMs = noctalia.state.get("ts.accumulatedMs") or 0
  deadlineMs = noctalia.state.get("ts.deadlineMs") or 0
  if mode == "TIMER" and status ~= "IDLE" then
    loadDraft(durationMs > 0 and durationMs or remainingMs)
  end
  panel.setNeedsFrameTick(true)
  render()
end

function onClose()
  panel.setNeedsFrameTick(false)
end

function onFrameTick()
  local nextDisplay = currentDisplay()
  if nextDisplay ~= lastFrameDisplay then render() end
end

noctalia.state.watch("ts.mode", function(v) mode = v; render() end)
noctalia.state.watch("ts.status", function(v) status = v; render() end)
noctalia.state.watch("ts.durationMs", function(v) durationMs = v; render() end)
noctalia.state.watch("ts.remainingMs", function(v) remainingMs = v; render() end)
noctalia.state.watch("ts.elapsedMs", function(v) elapsedMs = v; render() end)
noctalia.state.watch("ts.segmentStartMs", function(v) segmentStartMs = v; render() end)
noctalia.state.watch("ts.accumulatedMs", function(v) accumulatedMs = v; render() end)
noctalia.state.watch("ts.deadlineMs", function(v) deadlineMs = v; render() end)

adjustUnit = function(unit, delta)
  if mode ~= "TIMER" then return end
  setValue(unit, clampInt(valueFor(unit) + delta, valueMax(unit)))
  inputRevision[unit] += 1
  render()
end

function onEditSubmit()
  if editingUnit then
    inputRevision[editingUnit] += 1
    editingUnit = nil
    render()
  end
end

function onEditCancel()
  if editingUnit then
    setValue(editingUnit, editingOriginal)
    inputRevision[editingUnit] += 1
    editingUnit = nil
    render()
  end
end

isPendingDuration = function()
  local originalMs = durationMs > 0 and durationMs or remainingMs
  return draftSeconds() * 1000 ~= originalMs
end

function onTimerMode()
  if status ~= "IDLE" then return end
  editingUnit = nil
  mode = "TIMER"
  send("mode:TIMER")
  render()
end

function onStopwatchMode()
  if status ~= "IDLE" then return end
  editingUnit = nil
  mode = "STOPWATCH"
  send("mode:STOPWATCH")
  render()
end

function onStart()
  if status ~= "IDLE" then return end
  if mode == "TIMER" then
    local total = draftSeconds()
    if total > 0 then send("startTimer:" .. total) end
  else
    send("startStopwatch")
  end
end

function onApply()
  if mode == "TIMER" and status ~= "IDLE" and status ~= "ALARM" and isPendingDuration() then
    send("edit:" .. draftSeconds())
  end
end

function onToggle() if status == "RUNNING" or status == "PAUSED" then send("toggle") end end
function onReset()
  if mode == "TIMER" then
    loadDraft(durationMs)
  end
  send("reset")
  render()
end
function onDismiss() send("dismiss") end
function onClear() send("clear") end
