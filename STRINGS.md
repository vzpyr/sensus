# UI Strings & Casing Specification

This document provides the authoritative, zero-edge-case rules for casing, phrasing, punctuation, formatting, and tooltip usage across the entire application.

---

## 1. Capitalization & Casing

### 1.1 The Golden Rule: Universal Sentence Case
All user-facing strings must use **sentence case**. Capitalize only the first letter of the string (or sentence) and any proper nouns or recognized acronyms.
- **Allowed**:
  - Buttons / Actions: `Save note`, `Discard`, `Add item`, `Select all`, `Clear`
  - Navigation / Headers / Titles: `Notes`, `Archive`, `Trash`, `Settings`, `Edit note`, `Note details`, `Sort by`
  - Input Hints / Placeholders: `Search your notes`, `Title`, `List item`, `Passphrase`
  - Dialog Titles & Prompts: `Reset vault?`, `Delete note?`, `Discard changes?`
  - Menu Items & Options: `Dynamic pen`, `Stroke size`, `Move to trash`, `Delete forever`, `Last updated`
  - Status & Notifications: `Note moved to trash`, `Microphone permission denied`
- **Strictly Forbidden**:
  - **Title case**: `Dynamic Pen`, `Stroke Size`, `Stop & Save`, `Lasso Selector`, `Color & Background`, `Heading Style` are strictly disallowed.
  - **All caps**: `ALL NOTES`, `RESET`, `OK` are strictly disallowed (except standard acronyms like `URL`, `ID`, `PDF`, `HTML`, `PIN`).
  - **Mixed or random capitalization**: Never capitalize mid-sentence words unless they are proper nouns.

### 1.2 Proper Nouns & Acronyms
- **Product Name**: `Sensus` is a proper noun and remains capitalized.
- **Third-Party Trademarks**: Capitalize brand names according to their official branding (e.g., `Google Drive`, `Markdown`).
- **Acronyms & Units**: Standard acronyms (`ID`, `URL`, `PIN`) and dp notation (`2 dp`, `4 dp`) keep their casing.

---

## 2. Punctuation Rules

### 2.1 Periods
- **Titles, headers, tabs, action buttons, chips, menu items, and single-line tooltips**: Never end with a period.
  - *Correct*: `Notes`, `Add note`, `Discard`
  - *Incorrect*: `Notes.`, `Add note.`, `Discard.`
- **Single-line status messages, toasts, and snackbars**: Omit trailing periods.
  - *Correct*: `Note moved to trash`, `Note cloned`, `Nothing was recorded`
  - *Incorrect*: `Note moved to trash.`, `Note cloned.`
- **Multi-sentence descriptions or dialog body copy**: Each complete grammatical sentence must end with a period.
  - *Example*: `This will permanently delete all notes in your vault. This action cannot be undone.`

### 2.2 Question Marks
- Confirmation dialog titles and inline prompts that ask a direct question must end with a question mark.
  - *Correct*: `Reset vault?`, `Discard unsaved changes?`, `Delete note permanently?`
  - *Incorrect*: `Reset vault`, `Are you sure you want to delete this note`
- Question marks must never appear on buttons, tooltips, or menu triggers (e.g., action button must be `Reset`, not `Reset?`).

### 2.3 Ellipses (`...` or `…`)
- **Input Hints & Search Bars**:
  - Omit ellipses unless communicating incomplete input or an ongoing prompt.
  - Prefer clean noun or verb hints: `Search your notes`, `Title`, `List item`, `Find in note`, `Add label`.
- **Action Triggers & Menus**:
  - Do not use ellipses on buttons or menu items even if a modal or sheet opens (e.g., use `Export`, `Import`, not `Export...`).

### 2.4 Exclamation Marks
- **Zero tolerance**: Exclamation marks (`!`) are forbidden across all UI strings, alerts, confirmations, and errors. Maintain a calm, neutral, and professional tone.
  - *Incorrect*: `Welcome to Sensus!`, `Saved successfully!`, `Error!`
  - *Correct*: `Welcome to Sensus`, `Note saved`, `Could not save note`

### 2.5 Ampersands vs. Words
- Spell out `and` in UI strings (`Color and background`, `Stop and save`). Do not use `&` unless space is strictly constrained or part of a formal acronym.

---

## 3. Tooltip Decision Framework

Tooltips provide critical accessibility and discoverability, but superfluous tooltips create visual clutter and cognitive overhead.

### 3.1 When a Tooltip is REQUIRED
1. **Icon-only buttons and controls**: Every standalone `IconButton` or interactive icon with no visible text label must have a descriptive, sentence-case tooltip.
   - *Examples*: `tooltip: 'Undo'`, `tooltip: 'Sort notes'`, `tooltip: 'Add row'`, `tooltip: 'Dynamic pen'`
2. **Dynamic state toggles**: When an icon-only button changes behavior based on state, the tooltip must dynamically reflect the action that will occur on tap.
   - *Examples*:
     - Pin toggle: `Pin` when unpinned, `Unpin` when pinned.
     - Archive toggle: `Archive` when active, `Unarchive` when in archive.
     - Selection toggle: `Select all` when none selected, `Deselect all` when all selected.

### 3.2 When a Tooltip is FORBIDDEN
1. **Labeled buttons & chips**: Any widget with a visible textual label (`TextButton`, `FilledButton`, `ElevatedButton`, `FilterChip`, `ActionChip`, `ListTile`) must not duplicate its label as a tooltip.
2. **Text fields and inputs**: Do not put tooltips on standard text input fields where `hintText` or `labelText` is already present.
3. **Non-interactive elements**: Never put tooltips on passive text, status chips, or static icons.
4. **Self-evident destructive actions with a visible dialog**: When tapping an action immediately prompts a confirmation dialog with full context, avoid redundant hover text that restates the icon obviousness if already clear.

### 3.3 Phrasing Guidelines for Tooltips
- Must be a concise imperative verb phrase (1 to 3 words).
  - *Correct*: `Delete block`, `Previous match`, `Format text`, `Close`
  - *Incorrect*: `This button deletes the current block`, `Click to search`, `Done!`
- Sentence case, no trailing punctuation.

---

## 4. Phrasing, Tone & UX Patterns

### 4.1 Brevity & Clarity
- Remove conversational filler:
  - Say `Reset vault?`, not `Are you sure you want to reset your vault?`
  - Say `Delete note?`, not `Do you really want to delete this note?`

### 4.2 Action Buttons & Dialogs
- **Dismissive button**: Always use `Cancel` (never `Close`, `Dismiss`, or `No` for dismissive dialog actions).
- **Affirmative button**: Always use an explicit, affirmative verb reflecting the exact action (`Reset`, `Delete`, `Discard`, `Save`, `Remove`). Never use ambiguous terms like `OK` or `Yes`.

### 4.3 Error & Exception Messages
- Describe what happened plainly and objectively without assigning blame or displaying raw exception traces to end users when preventable.
- Follow the pattern: `Could not <action>: <reason>` or `Failed to <action>`.
- Use sentence case and no exclamation marks.
  - *Correct*: `Could not start recording: $error`, `Failed to export notes: $error`
  - *Incorrect*: `Error! Recording failed: $error!`

### 4.4 Empty States
- Consistently use a descriptive status: `Your notes appear here`, `Archived notes appear here`, `Trashed notes appear here`, `No matching notes`.
- Use sentence case, calm tone, no exclamation marks.

---

## 5. Standard Vocabulary Registry

To prevent inconsistencies, use these exact canonical terms across all screens and widgets:

| Context | Canonical String | Prohibited Variants |
| :--- | :--- | :--- |
| Search Placeholder | `Search your notes` | `Search notes...`, `Search...` |
| Filter/Find in Note | `Find in note` | `Find in note...`, `Search note` |
| Title Placeholder | `Title` | `Note Title`, `Title...` |
| Checklist Item Placeholder | `List item` | `Item...`, `Checklist Item` |
| Table Header Placeholder | `Header` | `Header...`, `Column header` |
| Table Cell Placeholder | `Cell` | `Cell...`, `Enter text` |
| Add Block Action | `Add to note` | `Add To Note`, `Insert` |
| Options Menu | `More options` | `Options`, `More` |
| Drawing: Dynamic Pen | `Dynamic pen` | `Dynamic Pen` |
| Drawing: Static Pen | `Static pen` | `Static Pen` |
| Drawing: Marker | `Marker` | |
| Drawing: Eraser | `Eraser` | |
| Drawing: Lasso | `Lasso selector` | `Lasso Selector`, `Lasso` |
| Drawing: Stroke Size | `Stroke size` | `Stroke Size` |
| Drawing Stroke: Fine | `Fine (2 dp)` | `Fine (2dp)` |
| Drawing Stroke: Medium | `Medium (4 dp)` | `Medium (4dp)` |
| Drawing Stroke: Thick | `Thick (8 dp)` | `Thick (8dp)` |
| Drawing Stroke: Heavy | `Heavy (16 dp)` | `Heavy (16dp)` |
| Background Options | `Color and background` | `Color & Background` |
| Sort Sheet Title | `Sort by` | `Sort Notes`, `Sort By` |
| Sort Direction | `Direction` | |
| Sort Ascending | `Ascending` | `Asc` |
| Sort Descending | `Descending` | `Desc` |
| Audio Stop Action | `Stop and save` | `Stop & Save` |
| Audio Placeholder | `Audio` | `Audio Recording` |
| Multi-select: None | `Deselect all` | `Select none`, `Unselect all` |
| Multi-select: Remainder | `Select remaining` | |
| Multi-select: All | `Select all` | |
| Sync Drawer Action | `Sync settings` | `Sync Settings`, `Sync` |
| Settings Drawer Action | `Settings` | `Settings Screen`, `Preferences` |
| Biometric Unlock Switch | `Biometric unlock` | `Biometric Unlock`, `Enable biometrics` |
| Biometric Test Action | `Test biometric authentication` | `Test Biometrics`, `Check Biometrics` |
| Biometric Unlock Action | `Unlock with biometrics` | `Biometric Unlock`, `Unlock with Biometrics` |
| Biometric Success Toast | `Biometric authentication succeeded` | `Success!`, `Authenticated` |
| Biometric Failure Toast | `Biometric authentication failed` | `Failed!`, `Authentication failed!` |
| Biometric Enabled Toast | `Biometric unlock enabled` | `Biometrics enabled!`, `Enabled` |
| Biometric Disabled Toast | `Biometric unlock disabled` | `Biometrics disabled!`, `Disabled` |
| Biometric Unsupported Subtitle | `Not supported on this device` | `Unsupported`, `Biometrics unavailable` |
| Biometric Not Enrolled Subtitle | `No biometrics enrolled` | `Not enrolled`, `No fingerprint` |
| Biometric Unlock Enabled Subtitle | `Unlock your vault using biometrics` | |
| Biometric Unlock Disabled Subtitle | `Use biometrics to unlock your vault` | |
| Biometric Test Subtitle | `Verify biometric authentication works on this device` | |
| Biometric Reason: Unlock | `Authenticate to unlock your vault` | `Unlock vault`, `Scan fingerprint` |
| Biometric Reason: Enable | `Authenticate to enable biometric unlock` | `Enable biometrics` |
| Biometric Reason: Test | `Authenticate to test biometric authentication` | `Test biometrics` |
| Biometric Credentials Expired | `Biometric credentials expired. Please enter passphrase` | |
| Sync Settings Saved Toast | `Sync settings saved` | `Settings Saved!`, `Saved` |
| Dismiss Preview Tooltip | `Dismiss preview` | `Close preview`, `Remove preview` |
| Link Preview Card | `Link preview` | `Preview`, `Web preview` |
| Sync Dialog Title | `Sync settings` | `Configure Sync` |
| Sync Server URL Hint | `Server URL` | `Server Url`, `URL...` |
| Sync Token Hint | `Auth token` | `Token...`, `Auth Token` |
| Sync Enabled Switch | `Enable sync` | `Enable Sync`, `Active` |
| Sync Action Button | `Sync now` | `Sync Now`, `Synchronize` |
| Sync Status: Idle | `Synced` | `Up to date` |
| Sync Status: Syncing | `Syncing` | `Synchronizing...` |
| Sync Status: Error | `Sync error` | `Error!` |
| Sync Status: Disabled | `Sync disabled` | `Disabled` |
| Sync Tooltip: Syncing | `Syncing` | `Synchronizing` |
| Sync Tooltip: Synced | `Synced` | `Up to date` |
| Sync Tooltip: Error | `Sync error` | |
| Sync Tooltip: Disabled | `Sync disabled` | |
| Note Remote Deletion Toast | `Note deleted remotely` | `Note was deleted!`, `Remote note deleted` |
| Settings Section: Privacy | `Privacy` | `Privacy Settings` |
| Link Previews Switch | `Link previews` | `Enable link previews`, `Web previews` |
| Link Previews Subtitle | `Fetch web previews for links in notes` | |
| Video Placeholder | `Video` | `Video File`, `Video Recording` |
| Video Play Action | `Play` | `Play video`, `Start` |
| Video Pause Action | `Pause` | `Pause video`, `Stop` |
| Video Back Action | `Back` | `Go back`, `Return` |
| Video Playback Error | `Could not play video in app` | `Error playing video`, `Video playback failed` |
| Video Open External | `Open in player` | `Open in external player`, `Play outside` |
| Video Export Action | `Export file` | `Export video`, `Share video` |
