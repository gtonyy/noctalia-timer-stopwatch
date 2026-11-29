# Timer Stopwatch

A Noctalia plugin for running one countdown timer or stopwatch at a time, with a compact bar widget and a shared control panel.

## Timer

- Configure hours, minutes, and seconds with inline numeric editing or the increment and decrement buttons.
- See the edited duration as a live preview before starting.
- Start, pause, resume, reset, clear, or apply an edited duration to an active countdown.
- Countdown timing is deadline-based, so delayed updates and suspend do not accumulate drift.
- On completion, play the optional bundled alarm once and show a Noctalia notification. Dismiss the alarm from the panel or bar.

## Stopwatch

- Start from zero, pause, resume, reset, or clear.
- Show elapsed time to hundredths of a second in the panel.

## Panel and bar

- The panel switches between Timer and Stopwatch while idle and shows the active session when opened.
- The bar widget displays the active timer or stopwatch, including a paused indicator and a completion warning. It renders no content while idle.
- Open the controls from the configured Noctalia time button or by left-clicking the bar widget.
- Bar actions: left click opens the panel; right click pauses or resumes the session, or dismisses a completed timer alarm; middle click clears the session.
- The bar uses a compact whole-second display. The panel shows hundredths of a second.
- Timer duration edits made during an active countdown stay pending until applied.

## Alarm setting

Toggle **Play completion alarm** in the plugin settings to enable or disable the bundled completion sound. Completion notifications are also shown by Noctalia.

## Session behavior

Only one timer or stopwatch can be active at a time. Session state is held in memory and is cleared when Noctalia or the plugin service restarts. Starting the other mode requires clearing the current session first. Stopwatch lap tracking and press-and-hold arrow repeat are not included.
