---
name: macos-alert
description: "Present a macOS alert when an Agent task completes. Use when you want to be notified that an Agent task has completed, and you want to see a summary of what was completed."
---
When you have completed a task, play a sound and present a macOS alert as the last step.

Run this command in the background so that the session does not wait for it:

afplay -v 0.5 "SKILL_DIR/TinyButton.wav"; osascript -e 'on run argv' -e 'tell me to activate' -e 'display alert (item 1 of argv) message (item 2 of argv) giving up after 30' -e 'end run' "Agent completed task" "SUMMARY"

- Replace SKILL_DIR with the absolute path of the directory that holds this SKILL.md file. TinyButton.wav lies next to it.
- Replace SUMMARY with one or two sentences that summarize what was completed.
- Write the summary as plain text, without double quotes, backticks, or dollar signs.
- Keep the title as it is: Agent completed task.
- Keep the order and the semicolon: the sound plays at half volume, and then the alert appears, also when the sound cannot be played.
- The alert closes by itself after 30 seconds. Do not wait for it, and do not report how it was dismissed.
- Use whatever your shell tool offers for running a command in the background. If it offers nothing, run the command as it is: it ends after 30 seconds at the latest.
- Do this on a Mac only. On another system, skip this step.
