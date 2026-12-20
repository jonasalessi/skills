---
name: ux-laws
description: Design, implement, or review web and mobile interfaces using seven UX laws. Use for UI layouts, onboarding, pricing, navigation, dashboards, settings, and forms when deciding what to emphasize, how to group choices, where to put controls, or how to show progress.
metadata:
  author: Jonas Alessi
---

# Seven UX Laws

Start with the task the person came to complete. Identify what they already know, the decision in front of them, and what they should see after acting. Use the brief, existing screens, and design system to infer this. Ask only if a missing answer would materially change the design.

For each important state, decide what deserves attention first. A first-time visitor may need to create a project. A returning visitor may need to reopen one. A comparison view may need several equally visible alternatives. Preserve the user's ability to choose.

## Make the design decisions

Use the relevant principles together. Apply them directly to the requested UI. Keep the names of the laws out of product copy. Preserve the existing feature set and avoid moving unrelated controls outside the requested scope.

### 1. Fitts’s Law · Can I reach it?

Place frequent actions near the content or control that precedes them. Make the whole visible control interactive, including its label. Give adjacent targets enough separation to avoid slips. Keep destructive actions away from routine ones. On a phone, check the actual tap area and whether the keyboard covers the next action.

### 2. Hick’s Law · What must I decide now?

Separate the current decision from choices that can wait. On a pricing page, make plan differences and total costs easy to compare. Defer optional add-ons until the relevant plan is selected. Keep terms that affect the choice visible before commitment. Preserve shortcuts for frequent users when extra steps would slow them down.

### 3. Zeigarnik Effect · Where did I leave off?

Make unfinished work recognizable when someone returns. Show completed tasks, identify the next unfinished one, and offer a direct way to resume. For example, pair “4 of 5 complete” with “Create first project.” Derive completion from actual saved state. Keep optional tasks separate from requirements.

### 4. Jakob’s Law · Does this work as expected?

Reuse the product’s established components and familiar platform behavior. A search field should look and act like search. A menu should open, close, and return focus predictably. Check labels, keyboard behavior, and Back navigation before introducing a custom interaction.

### 5. Goal-Gradient Effect · How close am I?

For a flow with a clear finish, show what remains and what completing it unlocks. Use “1 step left” when the count is reliable. If steps vary greatly in effort, name the remaining work. If the total is unknown, show the current stage. Use a single progress cue alongside the resume action. If “4 of 5 complete” is already visible, use the next line to explain what the last step unlocks. Skip progress meters for open-ended tasks.

### 6. Von Restorff Effect · What stands out?

Reserve the strongest visual treatment for the most important action or exception within a group. Use placement, whitespace, weight, and an explicit label so the distinction survives without color. If five buttons compete, reduce the emphasis on secondary actions while keeping them legible and reachable. Give urgent errors priority when they block the task.

### 7. Miller’s Law · What do I have to remember?

Group related information under labels users recognize. For example, organize a flat settings page into Account, Notifications, and Billing. Keep selected values, comparison criteria, and prior decisions visible where people need them. Treat “seven plus or minus two” as background, never as a limit on menu entries, columns, or controls.

## Resolve tradeoffs

- If the control is visible but hard to tap, adjust its target or position. If it is easy to tap but hard to spot, change the hierarchy.
- If people must choose among many similar options, clarify the differences. If they must remember details across screens, keep a summary in view. Hiding details can make comparison harder.
- Keep expert workflows dense when direct access matters. Use grouping and alignment before adding menus or steps.

## Check and deliver

Walk the primary path from entry through completion, then try the most likely interruption or error. Check whether the user can tell what to do, predict the result, and recover without losing work. For a working UI, verify relevant screen sizes, keyboard focus, and pointer or touch behavior where possible. Distinguish observed behavior from assumptions about a static mockup.

- **For design or implementation**, deliver the requested mockup, specification, or working UI. Use concrete labels, control locations, and state changes. Explain only the tradeoffs that matter.
- **For a review**, lead with the issue most likely to block the task. For each finding, identify the element, likely consequence, specific fix, and a way to verify it. Avoid claiming an effect on retention or conversion without evidence.
