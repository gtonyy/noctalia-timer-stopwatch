--!nonstrict
-- The service is the sole owner of session timing and transitions.
-- Wall clock deadlines keep countdowns correct across delayed ticks and suspend.
noctalia.setUpdateInterval(60000)

noctalia.state.set("ts.mode", "TIMER")
noctalia.state.set("ts.status", "IDLE")
noctalia.state.set("ts.startMs", 0)
noctalia.state.set("ts.segmentStartMs", 0)
noctalia.state.set("ts.accumulatedMs", 0)
noctalia.state.set("ts.deadlineMs", 0)
noctalia.state.set("ts.elapsedMs", 0)
noctalia.state.set("ts.durationMs", 0)
noctalia.state.set("ts.remainingMs", 0)
noctalia.state.set("ts.display", "00:00")

local startMs = 0
local segmentStartMs = 0
local accumulatedMs = 0
local elapsedMs = 0
local durationMs = 0
local remainingMs = 0
local deadlineMs = 0
local mode = "TIMER"
local status = "IDLE"
local alarmOn = noctalia.getConfig("alarm") ~= false
local alarmReady = false

local function scheduleNextUpdate()
  noctalia.setUpdateInterval(status == "RUNNING" and 1000 or 60000)
end

local function fmt(ms)
  local seconds = math.max(0, math.floor((ms + 999) / 1000))
  local h = seconds // 3600
  local m = (seconds // 60) % 60
  local s = seconds % 60
  if h > 0 then return string.format("%02d:%02d:%02d", h, m, s) end
  return string.format("%02d:%02d", m, s)
end

local function publish()
  noctalia.state.set("ts.mode", mode)
  noctalia.state.set("ts.status", status)
  noctalia.state.set("ts.startMs", startMs)
  noctalia.state.set("ts.segmentStartMs", segmentStartMs)
  noctalia.state.set("ts.accumulatedMs", accumulatedMs)
  noctalia.state.set("ts.deadlineMs", deadlineMs)
  noctalia.state.set("ts.elapsedMs", elapsedMs)
  noctalia.state.set("ts.durationMs", durationMs)
  noctalia.state.set("ts.remainingMs", remainingMs)
  noctalia.state.set("ts.display", fmt(mode == "TIMER" and remainingMs or elapsedMs))
end

local function clear()
  startMs, segmentStartMs, accumulatedMs, elapsedMs, durationMs, remainingMs, deadlineMs = 0, 0, 0, 0, 0, 0, 0
  status = "IDLE"
  scheduleNextUpdate()
  publish()
end

local function active() return status ~= "IDLE" end

local function startTimer(seconds)
  if active() then
    noctalia.notify("Timer Stopwatch", "Session already active", "Clear the active session before starting a timer.")
    return
  end
  seconds = math.floor(tonumber(seconds) or 0)
  if seconds <= 0 then return end
  mode = "TIMER"
  durationMs = seconds * 1000
  remainingMs = durationMs
  elapsedMs = 0
  startMs = noctalia.nowMs()
  segmentStartMs = startMs
  deadlineMs = startMs + remainingMs
  status = "RUNNING"
  scheduleNextUpdate()
  publish()
end

local function startStopwatch()
  if active() then
    noctalia.notify("Timer Stopwatch", "Session already active", "Clear the active session before starting a stopwatch.")
    return
  end
  mode = "STOPWATCH"
  startMs = noctalia.nowMs()
  segmentStartMs = startMs
  accumulatedMs = 0
  elapsedMs = 0
  status = "RUNNING"
  scheduleNextUpdate()
  publish()
end

local function command(raw)
  if type(raw) ~= "string" then return end
  local action, value = raw:match("^([^:]+):?(.*)$")
  local now = noctalia.nowMs()
  if action == "mode" and not active() then
    mode = value == "STOPWATCH" and "STOPWATCH" or "TIMER"
    publish()
  elseif action == "startTimer" then
    startTimer(value)
  elseif action == "startStopwatch" then
    startStopwatch()
  elseif action == "edit" and mode == "TIMER" then
    local seconds = math.max(0, math.floor(tonumber(value) or 0))
    durationMs, remainingMs, elapsedMs = seconds * 1000, seconds * 1000, 0
    if status == "RUNNING" then startMs = now; deadlineMs = now + remainingMs
    elseif status ~= "IDLE" then status = seconds > 0 and "PAUSED" or "IDLE" end
    publish()
  elseif action == "toggle" then
    if status == "RUNNING" then
      if mode == "TIMER" then remainingMs = math.max(0, deadlineMs - now)
      else
        accumulatedMs = accumulatedMs + math.max(0, now - segmentStartMs)
        elapsedMs = accumulatedMs
      end
      status = "PAUSED"
      scheduleNextUpdate()
      publish()
    elseif status == "PAUSED" then
      if mode == "TIMER" then deadlineMs = now + remainingMs end
      if mode == "STOPWATCH" then segmentStartMs = now end
      status = "RUNNING"
      scheduleNextUpdate()
      publish()
    elseif status == "ALARM" then
      clear()
    end
  elseif action == "reset" then
    if mode == "TIMER" then
      remainingMs = durationMs
      elapsedMs = 0
      if status == "RUNNING" then startMs = now; deadlineMs = now + remainingMs end
      if status == "ALARM" then status = "PAUSED" end
    else
      elapsedMs = 0
      accumulatedMs = 0
      if status == "RUNNING" then startMs = now; segmentStartMs = now end
    end
    publish()
  elseif action == "clear" or action == "dismiss" then
    clear()
  end
end

noctalia.state.watch("ts.command", command)

local accepted = noctalia.sound.load("timer-stopwatch-alarm", "sounds/alarm.wav", function(ok, err)
  alarmReady = ok
  if not ok then noctalia.log(`Alarm sound could not be loaded: {err}`) end
end)
if not accepted then noctalia.log("Alarm sound load was rejected") end

function onConfigChanged()
  alarmOn = noctalia.getConfig("alarm") ~= false
end

function update()
  local now = noctalia.nowMs()
  if status == "RUNNING" and mode == "TIMER" then
    remainingMs = math.max(0, deadlineMs - now)
    if remainingMs <= 0 then
      remainingMs = 0
      status = "ALARM"
      scheduleNextUpdate()
      noctalia.notify("Timer complete", "Your countdown has finished.")
      if alarmOn and alarmReady then noctalia.sound.play("timer-stopwatch-alarm") end
    end
    publish()
  elseif status == "RUNNING" and mode == "STOPWATCH" then
    elapsedMs = accumulatedMs + math.max(0, now - segmentStartMs)
    publish()
  end
end
