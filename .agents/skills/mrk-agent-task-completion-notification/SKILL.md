---
name: mrk-agent-task-completion-notification
description: "Present a macOS alert when an Agent task completes. Use when you want to be notified that an Agent task has completed, and you want to see a summary of what was completed."
---
When you have completed a task, present a macOS alert as the last step.

Run this command in the background so that the session does not wait for it:

osascript -e 'on run argv' -e 'tell me to activate' -e 'display alert (item 1 of argv) message (item 2 of argv) giving up after 30' -e 'end run' "Agent completed task" "SUMMARY"

- Replace SUMMARY with one or two sentences that summarize what was completed.
- Write the summary as plain text, without double quotes, backticks, or dollar signs.
- Keep the title as it is: Agent completed task.
- The alert closes by itself after 30 seconds. Do not wait for it, and do not report how it was dismissed.
