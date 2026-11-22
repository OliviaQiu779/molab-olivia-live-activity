# Culet interaction and prompt-library update

Validated November 9, 2026, using Xcode 27 and an iPhone 17 Pro simulator on iOS 26.5.

## Content and progress checks

The standalone Foundation checks pass across all fifteen decks:

- Fourteen built-in scenes × 24 distinct prompts = 336 scene-specific prompts; no full prompt text is duplicated between built-in scenes.
- One additional 24-prompt general deck serves custom scene names.
- Eight prompts each for Open, Explore, and Wrap up; every prompt has a brief topic cue.
- No repeats within a direction until its eight prompts are exhausted. Changing directions preserves earlier history; only an exhausted direction resets.
- JSON round trips, legacy progress decoding without history, invalid-index repair, and stable app/widget resolution pass.
- Serialized progress remains below 1 KB. Full decks are compiled locally, not included in the ActivityKit payload.

## Simulator UI checks

The test suite covers:

1. Conversation journey: scene preparation, refresh using the expanded catalog, direction changes, saving/removing, relaunch restoration, search, and custom scenes. End session opens the custom sheet; Keep going preserves the session, and confirmation clears it.
2. Hint Mode: the Profile toggle and explanation without an example card, preparation preview, full in-app question, hint-only system activity, refresh from the system, and synchronized full question on returning to the app. The test turns the preference off afterward.
3. Standard Live Activity: full-question system presentation, scene-specific refresh through its actual system button, and end-session confirmation.

The content/progress update passed the full suite: **3 tests, 0 failures**. The latest outline/toggle UI revision passed the two relevant journey and Hint Mode tests: **2 tests, 0 failures**. The final run includes the refined sheet background and three-line compact activity text. Actual simulator captures are included under Previews/.

Requested product copy has been checked: no unlock instruction, Discreet Lock Screen title, account/device disclaimer, or conversation philosophy footer remains in the relevant views. The rejected experimental empty Session layout is removed; this update retains the last delivered empty state.

## Limits

System activity captures come from Notification Center on an unlocked simulator. Physical-device authentication, Always-On, accessibility sizes, StandBy, and every Dynamic Island size still require device testing. The app does not alter iOS authentication rules.

For an existing phone installation, keep its bundle ID and team. End any running activity before installing this update because its activity data schema now uses scene IDs and progress instead of embedded decks. Preferences and saved prompt objects are retained, including legacy preference-key migration.

The latest UI refinement gives Keep going a full-width white capsule outline, matching the primary action height. Profile Hint Mode now contains only the toggle and short explanation; its example card and extra note are removed.


## 2026-11-20 — Prompt Library

- Original Culet project builds with Xcode 27 / iOS simulator; no signing identity or App Group changes.
- `Checks/PromptChecks.swift`: passed the existing 336-topic prompt and rotation regression checks.
- `Checks/LibraryChecks.swift`: passed per-scene JSON persistence, create/edit/delete, duplicate and length checks, atomic selection adds, corruption protection, empty library, and current-prompt activity payload budget.
- `CuletUITests.testPromptLibraryJourney`: passed on iPhone 17 Pro / iOS 26.5, including native tag choice, swipe Edit/Delete, relaunch persistence, and generation setup.
- `CuletUITests.testLiveActivityPresentation`: passed against the original repository, including activity text, refresh, bookmark handoff, and ending the session.
- Real Foundation Models generation is not verified by these simulator tests. The simulator showed the Apple Intelligence availability explanation. Verify output on an eligible iPhone with Apple Intelligence enabled and its model downloaded.
- Local test bundles are in the task workspace at `work/PromptLibraryJourney.xcresult` and `work/PromptLibraryActivity.xcresult`.


## 2026-11-20 — Prompt Library layout refinement

- Adopted equal Write your own / Generate buttons with a circular stage filter on the list header. All, Open, Explore, and Wrap up filtering runs locally; rows show full text and Yours without repeated stage pills.
- Replaced the editor’s custom tag panel with a native Conversation stage menu below the writing field. Added keyboard Done and dismissal when changing stage.
- Removed the permanent Apple Intelligence explanation from the generation form. A blank optional direction leaves Generate enabled; model availability failures are reported only after an attempt.
- Preparation now displays an explicit conversation icon plus Prompt Library text rather than relying on an icon-only toolbar label.
- Verified right-swipe Edit/Delete, the Culet green Edit action, muted red Delete action, and a smooth background fade.
- Clean simulator build and updated `testPromptLibraryJourney` passed on iPhone 17 Pro / iOS 26.5, including filters, inherited stage, add/edit/delete, relaunch persistence, clear generation form, and enabled blank-direction action.
- Final result: task workspace `work/PromptLibraryRefinedVerified.xcresult`. Screenshots: `work/prompt-library-refined-verified-screenshots`.
- Actual model output remains dependent on device model availability and is not exercised by this UI test.
