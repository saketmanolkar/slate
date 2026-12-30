# Slate · Design system

**In Place** is the selected direction. Keep the scene list visible while a row expands. Give the film title the strongest visual weight. Use Slate for app chrome and DATURA for the working film.

## Visual language

These values capture the approved iPhone prototype. They are starting points for native implementation, subject to accessibility and device checks.

| Role | Light | Dark |
| --- | --- | --- |
| Canvas | #EDEAE2 | #191916 |
| Primary text | #1E1E1A | #F1EEE6 |
| Secondary text | #64625B | #B6B3AC |
| Divider | #CFCCC4 | #3E3E38 |
| Secondary controls | #E1DED5 | #292926 |
| Accent | #FF5015 | #FF5015 |

Use a heavy, tightly spaced uppercase film title, light tabular scene numbers, medium-weight system labels and secondary settings. Reserve monospaced type for script text and short metadata. Use quiet dividers, open space and a small radial mark beside the title. Keep prose in mixed case. Use orange sparingly on the selected number, favourite or change indicator. Pair it with an icon, label or shape. Adjust foreground colours for readable contrast.

## iPhone

- Put Upload and Sync in the top toolbar with distinct accessible names. A small indicator means local changes await upload.
- Use a floating bottom control for Scenes and Resources. Keep the last row clear of it. Expand scene actions beneath the selected row. Preserve position when returning.
- Use large tap targets, with 44 points as the starting minimum. Keep Add Take and favourite controls usable one-handed. Make filename and notes optional.
- Use sheets for focused editing and confirmations. Preserve entered text on validation failure. Support larger text, VoiceOver, reduced motion and both appearances.

## Mac

Slate opens one resizable film window at 1100 × 740 points by default. Its sidebar starts at 256 points and can resize between 224 and 320 points. The selected scene, stage and shot stay available on a round trip to Resources. See [Mac shortcuts](../README.md#work-through-a-scene-on-mac).

Production uses two columns when the content area has at least 610 points. The selected shot has a narrow orange marker. At smaller widths a shot menu leaves room for the takes. The Shot status selector updates the active shot. Stars change the list in Post-production. Use the same two autosaving note fields in Pre-production and Post-production.

## States to show

| State | Response |
| --- | --- |
| No breakdown or shots | Leave the scene usable and show one obvious way to add an item. |
| No favourite takes | Explain that starring a take in Production puts it here. |
| Wrapped | Show Reopen Scene and keep existing takes visible. |
| Offline or failed upload | Keep the workspace usable and show which edits are still local. |
| Conflicting copies | Identify the newer server revision and offer a way to preserve both copies. |
| Unclear screenplay match | Show the old and new headings with nearby dialogue or action for comparison. |

The iPhone prototype established the visual direction. Its sample shots, revision preview and simulated transfers are examples. The final app icon remains open. See [Product requirements](ProductRequirements.md).
