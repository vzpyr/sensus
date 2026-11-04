# UI Strings & Casing Specification

This specification provides the authoritative, zero-edge-case rules governing all user-facing copy in the application. Any engineer or AI agent reading these rules must be able to deterministically produce identical, consistent copy across five core dimensions: **casing**, **punctuation**, **phrasing**, **formatting**, and **tooltip usage**.

---

## 1. Capitalization & Casing

### 1.1 The Universal Sentence Case Rule
Every user-facing string in the application—without exception—must use **sentence case**. Capitalize only the first letter of the string (or sentence), proper nouns, and recognized acronyms.
- **Buttons & actions**: `Save note`, `Discard`, `Add item`, `Select all`, `Clear`, `Cancel`, `Sync now`
- **Navigation, headers & titles**: `Notes`, `Archive`, `Trash`, `Settings`, `Edit note`, `Note details`, `Sort by`, `Color and background`
- **Input hints & labels**: `Search your notes`, `Title`, `List item`, `Passphrase`, `Add label`, `Server URL`, `Auth token`
- **Dialog titles & prompts**: `Reset vault?`, `Delete note?`, `Discard changes?`
- **Menu items & options**: `Fountain pen`, `Ballpoint pen`, `Stroke size`, `Move to trash`, `Delete forever`, `Last updated`
- **Status & notifications**: `Note moved to trash`, `Note cloned`, `Microphone permission denied`, `Sync disabled`

**Strictly Forbidden:**
- **Title case**: `Dynamic Pen`, `Stroke Size`, `Stop & Save`, `Lasso Selector`, `Color & Background`, `Heading Style`
- **All caps**: `ALL NOTES`, `RESET`, `OK`, `SAVE` (except formal acronyms: `URL`, `ID`, `PIN`, `PDF`)
- **Mixed or mid-sentence capitals**: Never capitalize words mid-sentence unless they are proper nouns (`Google Drive`) or acronyms (`URL`).

### 1.2 Proper Nouns, Brands & Acronyms
- **Product Name**: `Sensus` is a proper noun and remains capitalized.
- **Third-Party Brands**: Capitalize brand names per official branding (`Google Drive`, `Markdown`).
- **Standard Acronyms**: Keep conventional all-caps (`URL`, `ID`, `PIN`, `PDF`).

---

## 2. Punctuation Rules

### 2.1 Periods
- **Titles, headers, tabs, action buttons, chips, menu items, and single-line tooltips**: Never end with a period.
  - *Correct*: `Notes`, `Add note`, `Discard`, `Format text`
  - *Incorrect*: `Notes.`, `Add note.`, `Discard.`
- **Single-line status messages, toasts, and snackbars**: Omit trailing periods.
  - *Correct*: `Note moved to trash`, `Note cloned`, `Nothing was recorded`
  - *Incorrect*: `Note moved to trash.`, `Note cloned.`
- **Multi-sentence descriptions or dialog body copy**: Every complete grammatical sentence must end with a period.
  - *Example*: `This will permanently delete all encrypted notes and settings. This action cannot be undone.`

### 2.2 Question Marks
- Confirmation dialog titles and inline prompts that ask a direct question must end with a question mark.
  - *Correct*: `Reset vault?`, `Discard unsaved changes?`, `Delete note permanently?`
  - *Incorrect*: `Reset vault`, `Are you sure you want to delete this note`
- Question marks must never appear on buttons, tooltips, or menu triggers (the action button must be `Reset`, not `Reset?`).

### 2.3 Ellipses (`...` or `…`)
- **Action Triggers, Buttons & Menus**: Never use ellipses on buttons or menu items, even if a dialog or bottom sheet opens (use `Export`, `Import`, `Settings`, not `Export...`).
- **Input Hints & Placeholders**: Omit ellipses from input placeholders. Prefer clean noun or verb hints (`Search your notes`, `Title`, `List item`, `Find in note`, `Add label`, `Header`, `Cell`, `Audio`, not `Search...`, `Title...`).

### 2.4 Exclamation Marks
- **Zero tolerance**: Exclamation marks (`!`) are forbidden across all UI strings, alerts, confirmations, toasts, and errors. Maintain a calm, neutral, professional tone.
  - *Incorrect*: `Welcome to Sensus!`, `Saved successfully!`, `Error!`, `Failed!`
  - *Correct*: `Welcome to Sensus`, `Note saved`, `Could not save note`

### 2.5 Ampersands vs. Words
- Always spell out `and` in UI strings (`Color and background`, `Stop and save`). Never use `&` unless it is part of an official external trademark.

---

## 3. Phrasing & Tone

### 3.1 Brevity & Neutrality
- Remove conversational filler and artificial politeness:
  - Say `Reset vault?`, not `Are you sure you want to reset your vault?`
  - Say `Delete note?`, not `Do you really want to delete this note?`
- Use calm, objective descriptions rather than alarmist language.

### 3.2 Action Buttons & Dialog Choices
- **Dismissive button**: Always use `Cancel` (never `Close`, `Dismiss`, or `No` for dismissive dialog actions).
- **Affirmative button**: Always use an explicit, affirmative verb reflecting the exact action (`Reset`, `Delete`, `Discard`, `Save`, `Remove`). Ambiguous terms like `OK` or `Yes` are strictly forbidden.

### 3.3 Error & Exception Messages
- Describe what happened plainly and objectively without assigning blame or exposing raw internal stack traces.
- Pattern:
  - If an action failed with a reason: `Could not <action>: <reason>` or `Failed to <action>: <reason>`
  - Examples: `Could not start recording: $error`, `Failed to export notes: $error`, `Could not add image: $error`, `Could not play audio: $error`
- If an operation was blocked due to a missing prerequisite: state the prerequisite directly (`Microphone permission denied`, `Cannot export empty note`, `No notes to export`).

### 3.4 Empty States
- State plainly what content appears in the empty container:
  - Pattern: `<Entities> appear here` or `No matching <entities>`
  - Examples: `Your notes appear here`, `Archived notes appear here`, `Trashed notes appear here`, `No matching notes`

### 3.5 Tools, Options & Placeholders
- **Creative tools**: Use standard, natural terminology:
  - Inking / Drawing tools: `Fountain pen` (velocity/pressure-responsive ink), `Ballpoint pen` (uniform fixed-width stroke), `Marker`, `Eraser`, `Lasso`
  - Text formatting tools: `Bold`, `Italic`, `Underline`, `Strikethrough`, `Heading style`
  - Media & block creation: `Checklist`, `Drawing`, `Media`, `Audio`, `Table`
- **Input placeholders**: Clean noun or verb phrases:
  - Document & note: `Title`, `Note`
  - Lists & tables: `List item`, `Header`, `Cell`
  - Search & filter: `Search your notes`, `Find in note`
  - Metadata: `Add label`, `Passphrase`, `Confirm passphrase`, `Server URL`, `Auth token`
- **Action verbs**:
  - Options menu trigger: `More options`
  - Item insertion: `Add to note`, `Add item`, `Add row`, `Add column`
  - Item deletion: `Delete block`, `Delete item`, `Delete row`, `Delete column`, `Delete table`
  - Moving items: `Move to trash`, `Restore`, `Delete forever`

---

## 4. Formatting & Technical Data

### 4.1 Dimensional Units & Sizes
- Always separate numbers and units with a single space:
  - Stroke sizes: `Fine (2 dp)`, `Medium (4 dp)`, `Thick (8 dp)`, `Heavy (16 dp)`
  - Never write `2dp` or `4dp`.

### 4.2 File Sizes
- Format byte quantities with a single space before the standard binary metric prefix:
  - Examples: `512 B`, `24 kB`, `4.8 MB`, `1.2 GB`
  - Never omit the space (write `24 kB`, not `24kB`).

### 4.3 Time & Durations
- Single durations: format as `m:ss` or `h:mm:ss` with zero-padded seconds (`0:42`, `3:05`, `1:15:30`).
- Playback position counters: `<current> / <total>` with spaces around the slash (`0:15 / 1:30`).
- Timestamps: format dates with abbreviated 3-letter month, day, 4-digit year, and 24-hour time without trailing period (`Jan 15, 2026, 14:30`).

### 4.4 Counters, Progress & Overflows
- Search matches: `<current>/<total>` without spaces (`1/5`, `0/0`).
- Selection counters: `$selectedCount/$totalCount` (`3/10`).
- Overflow indicators: `+ <count> more` (`+ 2 more`, `+ 5 more`).

### 4.5 Technical Inputs & Network Endpoints
- Network labels: `Server URL` (acronym `URL` in all-caps), `Auth token`.
- Default endpoint placeholder: `https://sync.example.com`.

---

## 5. Tooltip Decision Framework

Tooltips provide accessibility and discoverability for icon-only controls. Superfluous tooltips create visual clutter and cognitive overhead.

### 5.1 When a Tooltip is REQUIRED
1. **Icon-only buttons and controls**: Every standalone `IconButton` or interactive icon with no visible text label must have a descriptive, sentence-case tooltip.
   - Examples: `Undo`, `Redo`, `Sort notes`, `Add row`, `Add column`, `Delete table`, `More options`, `Back`, `Play`, `Pause`, `Format text`
2. **Dynamic state toggles**: When an icon button changes behavior based on state, the tooltip must dynamically describe the action that will occur upon tapping:
   - Pin toggle: `Pin` when unpinned, `Unpin` when pinned. Multi-selection: `Pin all` when none pinned, `Pin remaining` when some pinned, `Unpin all` when all pinned.
   - Archive toggle: `Archive` when active, `Unarchive` when in archive.
   - Selection toggle: `Select all` when none selected, `Select remaining` when partially selected, `Deselect all` when all selected.
   - Obscured input toggle: `Show passphrase` / `Hide passphrase`, `Show token` / `Hide token`.
   - Search clear button: `Clear search`.

### 5.2 When a Tooltip is FORBIDDEN
1. **Labeled buttons & chips**: Any widget with a visible textual label (`TextButton`, `FilledButton`, `ElevatedButton`, `FilterChip`, `ActionChip`, `ListTile`) must not duplicate its label as a tooltip.
2. **Text fields and inputs**: Do not put tooltips on text fields where `hintText` or `labelText` is already visible.
3. **Non-interactive elements**: Never put tooltips on passive text, status chips, or static icons.
4. **Self-evident actions with confirmation**: Avoid redundant tooltips that describe self-evident modal prompts.

### 5.3 Phrasing Guidelines for Tooltips
- Must be a concise imperative verb phrase (1 to 3 words).
  - *Correct*: `Delete block`, `Previous match`, `Format text`, `Close`, `Add label`
  - *Incorrect*: `This button deletes the current block`, `Click to search`, `Done!`, `Delete` (when ambiguous)
- Sentence case, no trailing punctuation.
