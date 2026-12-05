# Gas Slider and Device Detail Mockups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the Flutter gas-threshold slider to 1000 and create three interactive HTML design variants for Jemuran and TV detail pages.

**Architecture:** The production change is limited to the existing Settings slider and its widget test; the existing persistence and `/config` synchronization remain unchanged. The detail pages are disposable, self-contained HTML sketches that share the application's maroon/cream visual identity and use the existing device assets.

**Tech Stack:** Flutter/Dart, `flutter_test`, standalone HTML/CSS/JavaScript

## Global Constraints

- Gas slider minimum is 100, maximum is 1000, and each step is 10.
- Saved gas values continue through `AppSettingsStore` and `Esp32Service.setGasThreshold`.
- Mockups are not production Flutter pages.
- Every variant contains interactive Jemuran and TV views in one HTML file.
- Use `assets/devices/jemuran.png` and `assets/devices/tv.png`; do not replace them with icons.
- Preserve the maroon, cream, gold, rounded-card identity of the current application.

---

### Task 1: Extend the gas-threshold slider

**Files:**
- Modify: `lib/screens/settings_screen.dart`
- Modify: `test/screens/settings_screen_test.dart`

**Interfaces:**
- Consumes: `SettingsScreen.gasThreshold` and `onThresholdChanged`.
- Produces: a `Slider` with `min: 100`, `max: 1000`, `divisions: 90`.

- [ ] **Step 1: Write a failing slider-range test**

After pumping `SettingsScreen`, locate the slider and assert:

```dart
final slider = tester.widget<Slider>(find.byType(Slider));
expect(slider.min, 100);
expect(slider.max, 1000);
expect(slider.divisions, 90);
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
flutter test test/screens/settings_screen_test.dart
```

Expected: FAIL because the current maximum is 600 and divisions are 50.

- [ ] **Step 3: Implement the approved range**

Change only the slider configuration:

```dart
Slider(
  value: gasThreshold.clamp(100, 1000).toDouble(),
  min: 100,
  max: 1000,
  divisions: 90,
  onChanged: (value) => onThresholdChanged(value.round()),
)
```

Clamping protects the widget if old persisted state is outside the new range without changing the persistence contract.

- [ ] **Step 4: Run focused verification**

Run:

```bash
flutter test test/screens/settings_screen_test.dart test/services/esp32_service_test.dart
flutter analyze lib test
```

Expected: all focused tests pass and analyzer reports no issues.

- [ ] **Step 5: Commit the production change**

```bash
git add lib/screens/settings_screen.dart test/screens/settings_screen_test.dart
git commit -m "feat: extend gas threshold setting to 1000"
```

### Task 2: Build three interactive HTML variants

**Files:**
- Create: `sketches/001-device-hero/index.html`
- Create: `sketches/001-device-hero/README.md`
- Create: `sketches/002-control-dashboard/index.html`
- Create: `sketches/002-control-dashboard/README.md`
- Create: `sketches/003-minimal-control/index.html`
- Create: `sketches/003-minimal-control/README.md`

**Interfaces:**
- Consumes: device assets through `../../assets/devices/jemuran.png` and `../../assets/devices/tv.png`.
- Produces: standalone mockups with `data-device="jemuran|tv"` tabs and a primary toggle.

- [ ] **Step 1: Create the Device Hero variant**

Build one mobile phone frame with:

```html
<button class="tab active" data-device="jemuran">Jemuran</button>
<button class="tab" data-device="tv">TV</button>
<img id="deviceImage" src="../../assets/devices/jemuran.png" alt="Jemuran">
<h1 id="deviceTitle">Jemuran</h1>
<button id="powerButton" aria-pressed="false">Aktifkan Jemuran</button>
```

JavaScript must switch title/image/content between Jemuran and TV and toggle active state, status text, and `aria-pressed`. Use a large product hero, nearby status pill, and two compact information cards below.

- [ ] **Step 2: Create the Control Dashboard variant**

Use a denser card grid with a status header, medium product image, large control card, automation/status cards, and recent-activity row. The same tabs must switch all device-specific copy and images. The primary button changes the visible device state.

- [ ] **Step 3: Create the Minimal Control variant**

Use a low-density remote layout: back control, tabs, centered product image, one-line state, one oversized circular/rounded power action, and one compact context card. The same interaction requirements apply.

- [ ] **Step 4: Write variant README files**

Each README must include these headings with variant-specific content:

```markdown
## Variant: <name>
### Design stance
### Key choices
### Trade-offs
### Best for
```

- [ ] **Step 5: Verify source completeness**

Run:

```bash
rg -n "data-device|deviceImage|powerButton|jemuran.png|tv.png" sketches/*/index.html
rg -n "Design stance|Key choices|Trade-offs|Best for" sketches/*/README.md
```

Expected: all three HTML files contain both device states and controls; all three README files contain the four required sections.

### Task 3: Visual verification and handoff

**Files:**
- Modify only the six sketch files if visual defects are discovered.

**Interfaces:**
- Consumes: all Task 2 variants.
- Produces: three visually checked HTML choices for user review.

- [ ] **Step 1: Serve the repository locally**

Run:

```bash
python3 -m http.server 4173
```

Open each URL at a mobile viewport around 390 × 844:

```text
http://127.0.0.1:4173/sketches/001-device-hero/index.html
http://127.0.0.1:4173/sketches/002-control-dashboard/index.html
http://127.0.0.1:4173/sketches/003-minimal-control/index.html
```

- [ ] **Step 2: Check each interaction**

For every variant, switch Jemuran → TV, toggle the primary action on and off, and confirm image, title, button copy, status, and active styling all update without reload.

- [ ] **Step 3: Check responsive layout**

Confirm no horizontal scrolling, clipped labels, overlapping product images, or controls below an unusable position at 390 × 844. Fix only the affected HTML/CSS and recheck.

- [ ] **Step 4: Run final Flutter verification**

Run:

```bash
flutter test test/screens/settings_screen_test.dart test/services/esp32_service_test.dart
flutter analyze lib test
```

Expected: focused tests pass and analyzer reports no issues.

- [ ] **Step 5: Keep sketches available for selection**

Do not integrate any variant into Flutter. Report all three paths and provide a concise comparison so the user can select one design or request a hybrid.
