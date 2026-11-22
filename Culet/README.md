# Culet

A glanceable conversation companion for iPhone. SwiftUI, ActivityKit, WidgetKit, App Intents. **iOS 26+ / Xcode 26+**; verified using Xcode 27.

用 Xcode 打开 **Culet.xcodeproj**，选择 **Culet** scheme。新版本已统一改名，移除白色线条插画，并让 App 和 Live Activity 共用渐变卡片。

![App screens](preview.png)

## Run on your iPhone

1. Connect and unlock the iPhone; trust the Mac and enable Developer Mode when prompted.
2. Open `Culet.xcodeproj`, choose the **Culet** scheme and your physical iPhone as the run destination.
3. Under **Signing & Capabilities**, choose your own Team and automatic signing for both **Culet** and **CuletActivity**. This copy retains your existing team identifier; signing certificates stay in your Xcode account.
4. Set the app identity in one place: select the blue project → **PROJECT Culet** → **Build Settings** → **All**; search for **CULET_BUNDLE_ID** under User-Defined. This copy already retains your existing registered app ID for both Debug and Release. Keep it to continue using your existing phone installation; edit this shared setting only if you intend to use a different app identity.
5. Leave the target Bundle Identifier expressions as generated. The main app uses `$(CULET_BUNDLE_ID)`, the extension uses `$(CULET_BUNDLE_ID).Activity`, and UI tests use `$(CULET_BUNDLE_ID).UITests`. They inherit the same prefix automatically.
6. Run. If Xcode still shows a previous identifier, use Product → Clean Build Folder.

不要只修改主 App 的 Bundle Identifier。这里已把前缀集中到 `CULET_BUNDLE_ID`，扩展会自动跟随，避免 “embedded binary is not prefixed” 报错。

For a simulator, select an iPhone running iOS 26 or later. No signing team, server, external packages, or API keys are needed for simulator use.

## Interface

- **Home:** fourteen scenes, search, categories, and custom scene names.
- **Preparation:** enter a scene card, preview prompts, choose duration and conversation direction, or open its Prompt Library from the configuration row below the preview.
- **Session:** refresh prompts, choose Open / Explore / Wrap up, and end.
- **Profile:** default preferences and ended-session count.
- **Live Activity:** a compact gradient prompt card on the Lock Screen, with matching scene color and custom refresh/end buttons; expanded Dynamic Island uses the same card surface inside its system-owned black container.

Scene titles use Title Case noun phrases: Mutual Friends, Networking Event, First Date, Party, Team Lunch, Family Gathering, Interest Meetup, Friend Reunion, Wedding, Campus Welcome, Neighborhood Chat, Travel, Conference Break, and Partner’s Family. **Mutual Friends** means meeting new people through friends you already know.

All cards use native radial and linear gradients from `Culet/Shared/CuletCardSurface.swift`. There are no decorative line illustrations, rings, tick marks, or capsule glyphs. The same source is compiled into both app and extension; the selected scene color is included in the activity attributes and restored with the session.

## Hint Mode

Off: show the complete question. On: replace it with a brief topic cue, such as “Ask what brought them here.” Profile provides a simple toggle and short explanation; the preparation card previews the actual selected scene. The scene name remains visible. This is a display preference, not a privacy or security lock. A change applies to the next session; it does not rewrite an already-running activity.

## Activity behavior

Manual refresh uses `LiveActivityIntent`. Lock Screen interaction may require authentication. The card fits within 156 points at standard text sizes. Very long prompts can be shortened visually to fit, while opening the app shows the full prompt. StandBy uses the system background treatment; the Dynamic Island’s outer black background belongs to iOS.

The requested end time is a `staleDate`, not an exact background end schedule. Expired sessions are ended when the app runs or returns to the foreground, or when the user ends them. If Live Activities are disabled or unavailable, the app explains that and continues as an in-app session.

Each of the fourteen built-in scenes has 24 distinct prompts: 8 Open, 8 Explore, and 8 Wrap up, with a short topic-specific cue for each prompt. There are 336 distinct built-in prompts and 24 additional general prompts for custom scenes. A direction does not repeat until all eight prompts have been shown. Switching direction, using the system refresh button, or relaunching preserves progress. Once a direction is exhausted, only that direction begins a new cycle. Prompt Library now supports on-device AI generation when Apple Intelligence is available. In-app timers rotate prompts within a stage and advance stages; these timers do not run continuously while iOS suspends the app.

This copy uses the existing Culet device-signing identity from your previous project. If updating an existing installation, retain your previously registered app bundle ID as `CULET_BUNDLE_ID` and the same team. Legacy preference keys are migrated when the bundle ID stays the same; a different bundle ID is a separate installation. End an old running activity before installing an updated build.

## Code map

| Folder | Responsibility |
|---|---|
| `Culet/App` | App entry, tabs, scene lifecycle, deep links |
| `Culet/Views` | Home, preparation, Session, Profile |
| `Culet/Design` | Theme, panels, prompt cards |
| `Culet/Models` | Scenes, the topic-specific prompt catalog, and persistent non-repeating progress |
| `Culet/Services` | Session persistence and activity lifecycle |
| `Culet/Shared` | Shared gradient surface, compact activity card, attributes, interactive intents |
| `CuletActivity` | Lock Screen and Dynamic Island configuration |
| `CuletUITests` | Conversation journey and system activity presentation checks |

## Checks

Run Product → Test on a fresh simulator installation. The system-presentation test pulls down Notification Center to inspect the live Lock Screen presentation and refresh it. It does not validate physical-device authentication or Always-On behavior.

Prompt-library checks:

```sh
mkdir -p /tmp/culet-module-cache
swiftc -module-cache-path /tmp/culet-module-cache Culet/Models/Conversation.swift Culet/Models/PromptCatalog.swift Culet/Models/PromptProgress.swift Checks/PromptChecks.swift -o /tmp/culet-prompt-checks
/tmp/culet-prompt-checks
```

Still deferred: scheduled starts, APNs rotation, accounts, sync, a final app icon, and distribution packaging.

## Interaction and content update

End session opens a small custom gradient bottom sheet with a filled **End session** button and a white outlined **Keep going** button. Canceling leaves both the session and the Live Activity running. Confirming ends the activity and clears the session. This replaces the system action-sheet confirmation.

Session no longer tells people to unlock their phone. The app does not change iOS authentication rules for system activity buttons. Profile contains preferences and the ended-session count; the account/storage disclaimer and conversation philosophy copy have been removed.

The default prompt catalog is compiled locally into **both** app and widget extension. Activity attributes contain the scene ID and session metadata; content state contains an index, direction, and small visited-index history. Full prompt libraries are never serialized into activity attributes or updates. New sessions transmit only the current prompt alongside progress, so user-written and generated text can appear in the widget without sending the complete deck. End a running activity before upgrading to this payload version. Local preferences are retained.

The previously proposed empty Session redesign was not adopted. The delivered empty state is retained in this update.

## Prompt Library

Each occasion has a labeled **Prompt Library** configuration row beneath the preview, with a live prompt count and trailing chevron; there is no leading icon. The navigation bar keeps its back button and centered Set the scene title. Equal, centered **Write Your Own** and **Generate** buttons sit above a count and stage menu (All / Open / Explore / Wrap up). Compact single-column cards, inset 32 points and at least 114 points high, show full prompt text with a restrained ocean-blue glow; personal entries have a pencil and Written by you signature. The background uses the existing Profile blue palette. Swipe the entire card right to reveal Edit (Culet green) and Delete (muted red) in transparent circular glass buttons on the left.

- Write a prompt, then use the native Conversation stage menu below the text editor. New writing and generation inherit the active library stage, defaulting to Open when All is selected. Editing keeps the prompt’s ID and updates its source to Yours.
- Generate accepts an optional direction and a stage selected from a three-option menu. Apple’s Foundation Models creates three suggestions; users select which to add. Try again generates new suggestions. No sample text is substituted when generation is unavailable.
- AI generation requires Apple Intelligence to be supported, enabled, and downloaded on the device. The generation form has no permanent Apple Intelligence explanation. Generate is enabled with a blank optional direction; if the model is unavailable, attempting generation shows an actionable error alert. Manual writing remains available. No API key or server is required. Physical-device generation must be verified on an eligible iPhone.
- Changes are saved atomically in Application Support/prompt-library.json, scoped by occasion ID. Deleted catalog prompts stay deleted across relaunches. A failed save leaves the editor and prior library intact. A damaged JSON file is not silently overwritten.
- Each prompt supports up to 240 characters; each occasion supports up to 120 prompts. Duplicate text within the same occasion is rejected. All prompts can be removed, but an empty library cannot start a session.
- Starting a session freezes its current library in Application Support/SessionPrompts/<session-id>.json. Changes made while that session is running apply to the next session. Live Activity intents read the frozen deck in the app process; the extension displays only the current prompt included in ContentState. No App Group or signing changes are needed. Legacy sessions retain their compiled deck.

Additional persistence checks (from this directory):

```sh
swiftc -module-cache-path /tmp/culet-module-cache Culet/Models/Conversation.swift Culet/Models/PromptCatalog.swift Culet/Models/PromptProgress.swift Culet/Models/PromptLibraryDocument.swift Culet/Services/PromptLibraryStore.swift Checks/LibraryChecks.swift -o /tmp/culet-library-checks
/tmp/culet-library-checks
```

`CuletUITests.testPromptLibraryJourney` exercises the native editor, stage tags, swipe actions, relaunch persistence, and generation setup. It does not assert real model output on a simulator.
