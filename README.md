# Timer Stopwatch for Noctalia

A countdown timer and stopwatch plugin for Noctalia, distributed as a custom Git plugin source.

## Install

Noctalia 5.6 or newer is required. In a terminal, add this repository as a plugin source and enable the plugin:

```sh
noctalia msg plugins source add timer-stopwatch git https://github.com/gtonyy/noctalia-timer-stopwatch
noctalia msg plugins enable local/timer-stopwatch
```

After enabling it, add **Timer Stopwatch → bar** once through the bar's **Add Widget** interface. The widget appears while a timer or stopwatch session is active and has no visible content while idle.

Open the control panel by left-clicking the bar widget or running:

```sh
noctalia msg panel-toggle local/timer-stopwatch:panel
```

To get later plugin updates:

```sh
noctalia msg plugins update timer-stopwatch
```

## Features

- Countdown timer with hours, minutes, and seconds, live duration preview, direct numeric editing, and increment/decrement controls.
- Start, pause, resume, reset, clear, and apply a pending duration edit to an active countdown.
- Deadline-based countdown timing that accounts for delayed updates and system suspend.
- Stopwatch with start, pause, resume, reset, and clear controls.
- Panel readouts to hundredths of a second and compact whole-second bar displays.
- Optional one-shot completion alarm sound and a Noctalia completion notification.
- One active timer or stopwatch at a time; session state is in memory and resets when the plugin service or Noctalia restarts.

## Bar controls

- Left click opens the control panel.
- Right click pauses/resumes the session or dismisses a completed timer alarm.
- Middle click clears the session.

The alarm sound can be enabled or disabled with **Play completion alarm** in the plugin settings. The plugin has no external package or command dependencies.
