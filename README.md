# Timer Stopwatch

A Noctalia plugin for a countdown timer and stopwatch, with a compact bar widget and a shared control panel.

## Plugin

| Item | ID |
| --- | --- |
| Plugin | `local/timer-stopwatch` |
| Bar widget | `local/timer-stopwatch:bar` |
| Control panel | `local/timer-stopwatch:panel` |
| Background service | `local/timer-stopwatch:service` |

## Usage

- Open the control panel from the configured Noctalia time button, left-clicking the bar widget, or by running `noctalia msg panel-toggle local/timer-stopwatch:panel`.
- Add **Timer Stopwatch → bar** to a bar once. It automatically displays the active session and renders no content while idle.
- The panel switches between Timer and Stopwatch while idle. It shows the active session when opened.
- Bar actions: left click opens the panel; right click pauses or resumes a session, or dismisses a completed timer alarm; middle click clears the session.

## Timer

- Configure hours, minutes, and seconds with inline numeric editing or the increment and decrement buttons.
- The large display previews the edited duration before the timer starts.
- Start, pause, resume, reset, clear, or apply an edited duration to an active countdown.
- Edits made during a countdown stay pending until applied.
- Deadline-based timing accounts for delayed updates and system suspend.
- On completion, Noctalia displays a notification and can play the bundled alarm sound once. Dismiss the alarm from the panel or bar.

## Stopwatch

- Start from zero, pause, resume, reset, or clear.
- The panel shows elapsed time to hundredths of a second; the bar uses a compact whole-second display.

## Settings and requirements

- **Play completion alarm** controls whether the bundled sound plays when a countdown reaches zero. Noctalia still shows the completion notification when sound is disabled.
- There are no external package or command dependencies.

## Session behavior

Only one timer or stopwatch can be active at a time. Session state is held in memory and is cleared when Noctalia or the plugin service restarts. Starting the other mode requires clearing the current session first. Stopwatch lap tracking and press-and-hold arrow repeat are not included.
