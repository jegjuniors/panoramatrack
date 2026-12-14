# PanoramaTrack — Handoff

**Version:** v50.0 *(estimated future days for holiday early payroll — **committed + pushed (db0d1c5), migration run Dec 14; device check pending**. v49.21: company time zone + server clock + DST period fix (shipped, device-checked Dec 14). v49.20: date readout under every clock field)*
**Last handoff update:** December 14, 2026

> This is the living handoff file. Sections 1–4 below are the current state — read them first.
> Everything under "Reference & History" is background: architecture, DB schema, standing build
> rules, key code locations, and the full version-by-version changelog.

---

## 1. Current Status — what was just completed

- **v50.0 — Estimated future days (holiday early payroll).** `app.js`/`index.html`/`styles.css`,
  **new `migration_estimated_days.sql` (run Dec 14)**. The office wants timecards handed in
  before Christmas, so the rest of the **current** pay period can be filled with estimated shifts:
  1. **Entry:** My Timecard "📅 Add estimated days (handing in early)" (self, open sites only), and
     "📅 Estimated days" beside "+ Add punch" in the supervisor log (crew first, "Show all
     employees" to widen) and the master log (full roster). One modal: tick employees, tick days
     (today → period end; Weekdays/All/None), start/end (defaults = scheduled start/end), jobsite,
     activities. A day that already has any punch for that employee is skipped (listed after).
  2. **Storage:** a normal punch row with `is_estimate=true`, planned in/out, `manual_entry=false`.
     Normal pay rules apply (7:00–3:30 → 8.0h), unlike the v49.7 open-shift estimate (exact).
  3. **Auto-correct:** kiosk clock-in on a day with an estimate **updates that row** (real time,
     `is_estimate=false`, actual site) — no duplicate. Being an update, `updated_at` moves, so the
     v49.12 "Updated since sent/export" flag + "re-export changed only" catch it. "Add a missed
     punch" (employee) / "+ Add punch" (supervisor/admin) on an estimated day replaces it the same way.
  4. **Not worked:** an estimate whose day ended with no clock-in shows red "⚠️ Estimated — not
     worked" (supervisor log row + card count, master log, admin correction modal, Submissions
     panel). Informational, never blocks, **never auto-deleted** (keep it for a paid stat holiday).
  5. **Edits:** an estimate edited for today/later stays one (end time required); moved to a past
     day it becomes a real manual punch.
  6. **Exports:** amber "(est.)" rows + own footnote on the employee, supervisor and master PDFs;
     master PDF header adds "PRELIMINARY — INCLUDES ESTIMATED DAYS"; Excel summary counts them.
  - Version badge/`app_version` → **v50.0** (whole-number bump, Julio's call). Detail in the changelog.
- **v49.21 — company time zone + server clock (+ pay-period DST fix).** `app.js`/`index.html`/
  `submission-notify-edge-function.ts`, **two migrations (both run Dec 14)**. Trigger: a Calgary
  employee's phone was set to Winnipeg and the app showed (and computed with) Winnipeg time.
  1. **Admin setting** "Company time zone" (Settings tab, top) → `pt_settings.app_timezone`,
     default `America/Edmonton`. Every clock, log, PDF, Excel, pay rule (rounding, scheduled
     start/end, estimates), day bucket, pay period and the clock in/out edit fields now use it via
     the new `z*` helpers (`zParts`/`zMake`/`zSetTime`/`zAddDays`/`zDayNum`/`zFromInput`/
     `zFromDateStr`; all `toLocale*` calls carry `timeZone:APP_TZ`). The phone's zone is ignored.
  2. **Phone-clock correction:** `syncServerClock()` reads the site's own HTTP `Date` header at
     boot + on wake (≥5 min apart); if the phone is ≥1 min off, `nowDate()` (which replaced every
     `new Date()`) uses server time, so a hand-set clock can't stamp a punch at the wrong moment.
  3. **Punch-screen notice** (`#kiosk-tz-note`, amber) when the phone's zone or clock disagrees.
  4. **Found + fixed a live bug:** the old `getPeriodByOffset` worked in device-local ms from a
     summer anchor, so since clocks fell back **Nov 1 2026 every period started on the Sunday**
     (e.g. Nov 29–Dec 13 instead of Nov 30–Dec 13). Status/notes/submission rows written since
     then carry that Sunday `period_start` → `migration_fix_period_start_dst.sql` moves them.
  5. Email notice date now in the company zone (Edge Function re-pasted + deployed Dec 14).
  - Version badge/`app_version` → v49.21. Detail in the changelog.
- **v49.20** — spelled-out date readout under every clock in/out field. No migration.
- **v49.19** — light-mode logo shown as a rounded dark card. CSS only.
- **v49.18** — employee "Export my timecard (PDF)" on My Timecard. No migration. Detail in the changelog.
- **v49.17** — start-time flag: supervisors now see/fix it, it holds back Send to office + Force
  submit, and a bug where any punch edit wiped the confirmed start time is fixed. No migration.
  Detail in the changelog.
- **v49.16 — employee notes on My Timecard** (supervisor/admin visible, printed on both PDFs, never
  Excel; new table `pt_timecard_notes`). `migration_timecard_notes.sql` **has been run** (Julio
  confirmed Nov 10, 2026: notes are working in the live app). Detail in the changelog.
- **v49.15** — first-day-of-new-period fixes: send-to-office's still-clocked-in check scoped to
  the period being sent, supervisor log opens on "Last" in the first 2 days of a period, Force
  submit warns when aimed at the new period. No migration. Detail in the changelog.
- **v49.12–v49.14** — "Updated since sent/export" flags (with the `updated_at` migration + its fix,
  run Sept 8), a single flag instead of two, and re-export clearing it on both the admin and
  supervisor sides. All verified on the live app Sept 8. Detail in the changelog.

## 2. Active State

- **v50.0 committed + pushed to `main` (db0d1c5); `migration_estimated_days.sql` run Dec 14.**
  Files: `app.js`, `index.html`, `styles.css`, new `migration_estimated_days.sql`, this file. `node --check app.js` OK. Harness (33 assertions,
  real functions sliced from `app.js`): day options (today → period end, none after it, all 14
  before it), shift times incl. overnight + DST day, row builder (skip days with a punch,
  string/number ids, same day twice → one row), clock-in matching (earliest estimate that day,
  Calgary 23:59 vs 00:01 edge, real punches never picked), not-worked flag, edit rule, pay rules
  (estimate 8.0h vs open-shift synthetic 8.5h), no start-time flag on estimates, PDF row flags,
  `dbRowToEntry` with/without the column. **Not checked on a device / live DB.**
- **Branch:** `main` — **v49.21 committed + pushed (66925b7), both migrations run Dec 14** (working tree: `app.js`, `index.html`, `submission-notify-edge-function.ts`, new `migration_app_timezone.sql` + `migration_fix_period_start_dst.sql`, this file). `node --check` OK. Harnesses (real code sliced from `app.js`): 37 time-zone assertions give byte-identical results with the machine set to Calgary, Winnipeg, Newfoundland, Tokyo and UTC (DST days, midnight edges, rounding, sched start/end, input round-trips, periods); a ~3,800-sample sweep May 2026–Dec 2027 confirms every period is Mon 00:00–Sun 23:59 Calgary and matches the old code wherever the old code was right; 6 server-clock assertions (1 h behind, 20 min ahead, 20 s ignored, missing header, file://). **Real-device check DONE (Dec 14, 2026):** badge v49.21, Calgary time on a phone set elsewhere, notice, periods and sent states all confirmed by Julio. v49.20 committed + pushed Nov 12. Untracked scratch files `CURRENT_STATE.md`, `app-DESKTOP-DIE9BC6.js`, `index-DESKTOP-DIE9BC6.html` are OneDrive/old copies and deliberately not committed.
  v49.16's notes still need their migration, see below.
- **Build/test status:** no build step and no CI — the app is static `index.html` + `app.js` +
  `styles.css` served as-is. `node --check app.js` passes (current working tree, v49.18 included).
  Ad-hoc assertion harnesses (established pattern): v49.18's export helpers (17 assertions, run
  against the *real* functions extracted from `app.js` with the real jsPDF 2.5.1 from npm — gate:
  no punches / no status row / `open` row block, `emp_submitted`/`sup_submitted`/`exported` pass,
  multi-site with one site still open blocks and names it, a status row for a different site
  doesn't count; filename sanitizing; pending-waive info counts only closed, undecided,
  non-estimated punches and its day|site key matches the consolidated row; pending waive still
  deducts lunch (office number); a 5-row card + 500-char note renders on 1 page, a long card
  paginates with the continuation header and puts TOTAL/footnotes/notes/signature on the last
  page — text-extracted with `pdftotext`, **not eyeballed as an image**); v49.17's start-time helpers (18 assertions, run
  against the *real* functions extracted from `app.js` — the exact-ms compare reproduces the old
  bug on a 6:51:37.412 punch while `clockInMinuteChanged` correctly says "unchanged"; a real
  one-minute move, 59.999s edge and a move to 7:00 still count as changed; `needsStartTimeConfirm`
  unchanged; `splitHeldByStartTime` holds only the flagged (employee, site) pairs, matches string
  vs number ids, doesn't hold the same employee's other site, tolerates null input, and holds
  nothing when the feature is off); v49.16's notes helpers (38 assertions, run
  against the *real* helper block extracted from `app.js` with a mocked Supabase client — HTML
  escaping incl. a `<script>` note, PDF-safe text keeps curly quotes/dashes/Latin-1 and swaps emoji
  for `?`, save = trimmed upsert on `employee_id,period_start` with period_end, 500-char cap, blank
  note deletes, upsert/delete errors return `ok:false`, read errors degrade to "no note", blank
  notes skipped, range fetch uses `period_start <= to AND period_end >= from`, PDF lines wrap and
  match employee ids as string or number, multi-period notes get the date prefix, reserve height
  math); v49.15's `supLastPeriodUnsent` (4 assertions —
  dedupes (emp, site) pairs, missing status row = open, `emp_submitted` still counts as unsent,
  `sup_submitted`/`exported` excluded, empId narrowing, empty sites → []); v49.14's `officeSnapshotAt` + the supervisor
  flag predicate (7 assertions — lit when a punch changed after send and not yet re-exported,
  still lit when exported *before* the edit, clears once re-exported *after* the edit, falls back
  to `sup_submitted_at` if `exported_at` is somehow missing, not lit with no change / at
  emp-stage, null row → null); v49.13's re-export stamp-pair builder (6 assertions — both
  exported site-rows of a fully-exported employee get stamped, a not-yet-exported site-row in a
  mixed employee is skipped, an employee with no exported rows / empty rows / an unknown id all
  produce nothing without crashing, and a multi-employee batch stamps only the exported rows
  across the set); v49.12's `changedSince`/`anyChangedSince`/
  `employeeChangedSinceExport` (11 assertions — flags a change after the threshold, doesn't flag
  before it or with no threshold yet, doesn't crash on a missing `updatedAt`, the core scenario
  of an existing punch edited after submission being caught, the export-side helper correctly
  ignoring not-yet-exported employees and scoping correctly to one jobsite vs. "all sites"),
  v49.10's `withMasterEstimates` mapping (6 assertions), v49.9's `consolidatePunchesByDay()` (14
  assertions), v49.8's `estDefaultTimeStr`/`estRowHours` (6 assertions), v49.7's clear-on-close
  payload predicate + overnight-edge estimate math (5 assertions), the v49.4 catch-up predicate
  (8 assertions), the v49.5 edit-save predicate (4 assertions), `needsStartTimeConfirm()` (9
  assertions, v49.3), submission-notify item-building (8 assertions, v49.1) — all pass.
  **Real-device check DONE (Sept 8, 2026):** v49.12 (flag appears after an edit), v49.13
  (double-flag gone; admin Submissions panel pill clears on re-export) and v49.14 (supervisor
  Time Log "Updated since sent" also clears on the re-export) all confirmed working against the
  live app. Still open from earlier versions: v49.9 – v49.11's real-export/real-PDF checks
  (overlapping-punch flag on a real PDF, master PDF estimate fallback, jsPDF glyph fix) if they
  haven't been eyeballed on a real export yet.
- **Migrations:**
  1. `migration_v48_start_time.sql` — already run. `punches.declared_start_time` + 5 `pt_settings`
     columns.
  2. `migration_submit_notify.sql` — already run. `pt_settings.submit_notify_enabled` /
     `submit_notify_emails`.
  3. `migration_estimated_clock_out.sql` — already run.
  4. `migration_punch_updated_at.sql` — run. Adds `punches.updated_at` + the update trigger. Its
     backfill was clobbered by a statement-ordering bug — see #5.
  5. `migration_punch_updated_at_fix.sql` — **run (Sept 8, 2026).** Corrected the backfill broken
     by #4; `punches.updated_at` is now correctly seeded to each row's `clock_in`.
  6. **`migration_timecard_notes.sql` — run (confirmed working Nov 10, 2026).** Creates `pt_timecard_notes` (employee_id,
     period_start, period_end, note, updated_at; unique on employee_id+period_start; RLS disabled
     like the rest). Ran before Oct 30, 2026 (presumably), so it got Supabase's old automatic Data
     API grants — it has no explicit GRANTs in the file, which is fine for the live table only.
  7. **`migration_app_timezone.sql` — run (Dec 14, 2026).** Adds `pt_settings.app_timezone` (default
     `America/Edmonton`). Existing table → no new GRANTs. Until it runs the app still uses Calgary
     (default) and Settings saves the pay rules but warns the zone wasn't saved.
  8. **`migration_fix_period_start_dst.sql` — run (Dec 14, 2026); preview counts now 0.** Three
     clashing pairs (employee 60, Bluevale, Nov 1/15/29) were resolved by hand: kept the Monday
     `sup_submitted` rows 353/375/390, deleted the Sunday `emp_submitted` rows 350/365/383.
     Moves Sunday `period_start` keys (15-day span) to the Monday in `pt_timecard_status`,
     `pt_timecard_notes`, `submissions`. Run it **right after deploying v49.21**, and once more a
     day or two later (phones still on the old version keep writing Sunday keys until they reload).
  9. **`migration_estimated_days.sql` — run (Dec 14, 2026).** Adds `punches.is_estimate boolean
     NOT NULL DEFAULT false` + a partial index for the clock-in lookup. Existing table → no new
     GRANTs. (Without it, saving estimates fails with a "needs a database update" message and
     clock-in just inserts as before — lookup errors are ignored.)
  - v49.3 through v49.6, v49.11, v49.13, v49.14, v49.15 added no migration.
- **Submission-notification feature:** code-complete, Edge Function deployed, `RESEND_API_KEY`
  secret set, settings UI wired, confirmed working. Still being watched over a full pay period.

## 3. Next Steps

v0. **v50.0 is live (pushed db0d1c5, migration run Dec 14) — device check before the holiday
   payroll run:** (a) My Timecard → 📅 → tick a few
   days → they show amber "📅 Estimate", the day totals use normal pay rules, Submit shows the
   estimate wording. (b) Next morning, clock in on an estimated day → the estimate row becomes the
   live punch (one row, not two; supervisor sees "Updated since sent" if it was sent). (c) Supervisor
   bulk-add for 2–3 crew; check the skipped-days alert. (d) A day left unworked shows the red
   "Estimated — not worked" flag the day after. (e) Eyeball the three PDFs ("(est.)" rows, footnote,
   master header line) and the Excel summary message. (f) The modal on a phone (long employee list
   scrolls inside the modal — native scrollbar is invisible on mobile; fine for a short list).
v1. **After the holidays:** admin uses "re-export changed only" for the true-up; clear any
   "not worked" estimates that shouldn't be paid before the final export.
00. **v49.21 shipped + device-checked Dec 14.** Only follow-up: re-run the
   `migration_fix_period_start_dst.sql` preview in a day or two (should stay 0; if not, run step 2).
000. **Check exports/periods since Nov 1** for the Sunday bug's side effects: a Sunday shift on a
   period's first Sunday could appear in two periods, and the Excel week grid started on Sunday
   (the period's last Sunday was dropped as "outside the 14-day grid", with a warning). Only matters
   if anyone worked Nov 1, 15, 29 or Dec 13.
0b. **Real-device check v49.20 date readout:** open Edit punch / Add missed punch (employee) and
   Edit punch / Add manual punch (supervisor/master) on a day-first phone — the bold line under
   each clock field matches the picker, updates on picking a date and on the quick-set buttons,
   is hidden when the field is empty, and is readable in Light and Dark.
0a. **Real-device check v49.19 logo:** kiosk + headers in Light and Auto(light OS) show a rounded dark card; Dark mode unchanged.
0. **Real-device check v49.18 (employee PDF export):** (a) on an *unsubmitted* card, tap
   "📄 Export my timecard (PDF)" → "Submit your timecard first" alert; after submitting, pull back →
   blocked again. (b) On a submitted card: tap Export → "ready" confirm → "Share / save PDF" opens
   the share sheet on **iOS (installed PWA) and Android**; cancelling the sheet does nothing; on
   desktop it downloads. (c) Eyeball the PDF as an image: header badge/"Generated" text don't
   collide, "SUBMITTED:" row, a multi-site employee, an open punch with an estimate (shows
   "(est.)"), a day with a pending lunch waive (shows `*` + footnote and the hours include the
   lunch deduction), and a long ~500-char note near the signature line. (d) Confirm an unsaved note
   still being typed gets saved and printed. **Possible follow-up:** email the PDF — needs an
   `employees.email` column + a new Edge Function (Resend attachments work; keep it
   stored-address-only and re-check `pt_timecard_status` server-side). Deliberately not built.
1. **Real-device check v49.17:** (a) on an employee with an early punch that has a confirmed start
   time, edit only its jobsite/activities/clock-out — the "⚠ Confirm your start time" banner must
   *not* reappear (and editing the clock-in itself should still re-flag it); (b) as a supervisor, an
   unconfirmed early punch shows "⚠️ Start time?" + "Set start" in the Time Log and the card summary
   count; "Set start" resolves it; (c) per-employee Send to office is blocked with that punch
   unresolved, batch "Submit site to office" holds that employee back (and says so), and Force
   submit lists it in "Fix these first". **Then** have the admin/supervisor re-set any start times
   the old bug wiped (they'll now show up flagged in the supervisor log).
2. **Real-device check v49.16** (migration already run; notes confirmed working):
   write a note on My Timecard (tap away → "Saved ✓"; reopen → it's still there; switch to last
   period → box reflects that period), confirm it shows in the supervisor Time Log (📝 + boxed
   block), the admin correction modal, and the Submissions-panel 📝; export a supervisor PDF and a
   master PDF and eyeball the "EMPLOYEE NOTES:" block (a long ~500-char note near the signature
   line on a full page is the case most worth checking — layout can't be rendered here); confirm
   an Excel export has no note. Also try a note with an emoji (PDF should show `?`, not garbage).
3. **Check the employees force-submitted on Monday Sept 21.** If any show "Submitted" for the
   *current* period (Sept 21 – Oct 4) instead of last, send them back (or have them pull back).
   **Real-device check v49.15 on the next period start (Mon Oct 5):** the log should open on "Last",
   force submit on "Current" should warn, and sending last period shouldn't ask about Monday's
   open punches.
4. **Watch the "Updated since sent/export" flag volume across the roster** over the next pay
   period now that v49.12–v49.14 are verified and the backfill is correct. A sudden burst of
   stale flags on untouched timecards would mean something's re-stamping `updated_at`
   unexpectedly (or the backfill didn't fully take) — but the Sept 8 device check was clean.
5. **Confirm whether the Excel-export crash (fixed in v49.9) explains any of the Report-tab vs.
   Submissions-panel `stage='exported'` divergence** noted below — worth checking whether any
   already-"final" periods exported via Excel are missing their stamp because of it.
6. Have an admin re-check the Submissions panel for any other supervisor-employees who may have
   the same v49.4 stuck-banner symptom on past periods (anyone whose period was paid out via the
   Report tab rather than the Submissions-panel export will have been affected) — the code fix
   stops new nags but doesn't retroactively touch already-mis-flagged rows.
7. **Watch v49.3 flag volume.** Any early clock-in (even a couple minutes) technically "needed"
   a start-time selection under the v48.0 logic, so the new banner/block may surface more punches
   across the roster than the one employee/two days that prompted it. If it's noisy, revisit the
   grace-window behaviour and/or add a context-specific **Cancel** button to the retroactive fix
   modal (`openStartTimeFix` currently reuses the forced, no-dismiss v48.0 popup markup).
8. **App-wide safe-area pass.** v49.2 was a one-off restore; every other `.screen` and every
   fixed-overlay modal still uses flat inline padding and isn't safe-area-aware. A single
   consolidated pass is easier to keep from silently reverting than scattered one-offs.

## 4. Blockers / Notes

- **v50.0 rules:** `isEstimate` (DB `is_estimate`, a stored estimated day — normal pay rules) is
  deliberately separate from `estimatedOut` (transient synthetic close — exact, no rules) and
  `employeeEstimatedOut` (v49.7 note on an open punch). An estimate must always have a clock-out,
  or the kiosk would treat it as "still clocked in" — every write path enforces that. Estimates
  are current-period only and never auto-deleted.
- **v49.21 rule:** never use `new Date()`, `getHours`/`setHours`/`getDate`/`setDate`/`getDay`, a
  `toLocale*` call without `timeZone:APP_TZ`, or `new Date('YYYY-MM-DD…')` for wall-clock work —
  use `nowDate()` and the `z*` helpers. `fmtDtReadout` is the one deliberate exception (pure
  calendar maths on a string). Server-clock sync relies on the Netlify response `Date` header
  (same-origin, no service worker); it silently does nothing on `file://`.
- **The Supabase MCP connector points at a different project ("Order Tracker")**, not
  PanoramaTrack's database — live data can't be queried from Claude sessions; migrations are still
  run by hand.
- **Report-tab export vs. Submissions-panel export still diverge** — and v49.9 found a plausible
  mechanism: `doMasterExcelZip()` was throwing a `ReferenceError` on every single Excel export
  (fixed this version — see Current Status), which meant the `stage='exported'` stamp a few lines
  later never ran, for *either* the Report tab or a Submissions-panel export where "Excel" was
  the chosen format. Still open: whether the Report-tab/Submissions-panel distinction itself
  should remain (admin can "finish" a period via Report tab and `pt_timecard_status` never
  reflects it) — worth deciding whether Report-tab export should also stamp status, or whether
  Submissions-panel export should become the only sanctioned path for closing out a period.
- **Supabase Data API grants (effective Oct 30, 2026 — notice emailed to Julio).** Supabase no
  longer auto-grants Data API access to *new* tables in `public`. **Existing tables are untouched** —
  nothing in the live app breaks. But any **new table** (or any migration / new project / preview
  branch / local `supabase db reset` that creates one) needs explicit GRANTs in the same migration,
  or the Data API returns "permission denied" with the exact GRANT to run. This app talks to
  Supabase with the **anon** key (`app.js` line 3) and the Edge Function uses **service_role**, so
  every new table needs both. Because the app both reads *and writes* via anon, grant the full
  set to anon (Supabase's email example only grants SELECT to anon — not enough here):
  ```sql
  grant select, insert, update, delete on public.<table> to anon;
  grant select, insert, update, delete on public.<table> to authenticated;
  grant select, insert, update, delete on public.<table> to service_role;
  ```
  `generated always as identity` columns need no extra sequence grant (a `serial`/`bigserial`
  column would need `grant usage, select on sequence …`). Granting anon full access matches the
  current wide-open RLS-off posture — it is not a new exposure, but it is another reason the RLS
  pass below matters. Also check Supabase → Settings → Data API to confirm which tables are
  exposed. **Not an open item for the live DB:** `pt_timecard_notes` already exists and works.
  But `migration_timecard_notes.sql` and `v37.1_supabase.sql` (the base schema) contain no GRANTs,
  so re-running either on a fresh project / preview branch / `db reset` would need them added.
- **Backlog — employee email collection (parked Nov 10, 2026, design discussed only, no code).**
  Idea: when an employee with no email on file clocks in, show a dialog asking for it, store it on
  `employees`, and show it in the add/edit employee modal (`openEmpModal`, `app.js:4573`). Needs a
  nullable `email` column (migration; no new grants since the table exists), mapping at the
  `app.js:641` employee load, and the modal save payload must always include `email` or editing a
  name would blank it. Open design choices: never block the punch (record it first, ask after —
  recommended); skippable and re-asked each clock-in until filled (recommended) vs once a day vs
  mandatory; type-twice/confirm step against typos; sequence after the start-time-picker and
  credited-time popups instead of stacking; clock-in only; same prompt for supervisors/admin; an
  "Update my email" link on My Timecard. Unverified addresses are a concern if the emails will
  carry timecard PDFs (deferred "email-the-PDF"). Emails would live in the publicly readable
  `employees` table, so the RLS Option B work below is a sensible prerequisite.
- **Supabase RLS is disabled.** The anon key currently allows full read/write/delete on
  `punches` and likely every other table. Do **NOT** enable RLS (or click Supabase's "Resolve
  issue") without writing policies first — with the anon key and no policies it takes the whole
  app offline. Needs a deliberate pass: RLS + policies (or move writes behind a server function)
  + key rotation.
  **Backlog — planned approach (Option B), parked Nov 10, 2026 until Julio can test on a weekend
  when nobody is clocking in.** Auth is entirely client-side today (full `employees` table incl.
  `pin`/`supervisor_password` loaded into the browser; `MASTER_PASSWORD` hardcoded at `app.js:19`),
  so RLS policies alone can't tell users apart — every caller is `anon`. Option B closes the worst
  leaks without the full rewrite: (1) verify PIN / supervisor password / master password
  server-side via a `security definer` Postgres function or Edge Function; (2) change
  `app.js:641` `select('*')` on `employees` to an explicit column list (a column-level REVOKE
  makes `select('*')` fail with permission denied); (3) deploy that app version first and verify
  real logins on a phone while old access still works; (4) **last**, `REVOKE select (pin,
  supervisor_password) ON employees FROM anon` — rollback is one `GRANT`, keep it ready; (5) move
  the master password out of the JS and change it. No extra cost (functions are included; a
  second Supabase project is optional — a free one works, or Pro bills extra project compute).
  If a staging project is used, the base schema needs explicit GRANTs (see Data API grants note)
  and the hardcoded URL/key at `app.js:3-4` need a swap. Full per-role RLS with signed tokens
  (Option C, ~5–8 versions) stays a later project. Do this *before* collecting employee emails
  if possible — emails would join the same publicly readable table.
- **Plaintext secrets in DB:** employee PINs and `supervisor_password` are stored plaintext.
  Hashing is on the security short-list.
- **No kiosk lock screen** — the app doesn't return to PIN entry after inactivity.
- **v49.3 limitation (not built):** the retroactive start-time fix modal has no Cancel — a
  mis-tap commits to picking some time. See v49.3 in Current Status above.
- **Standing build gotchas** (full text under Reference & History → Standing Build Rules):
  dark-mode needs explicit `var(--txt*)` colors on every text element; keep `#app` free of
  `transform`/`filter`/`contain` so `position:fixed` bars work; use the JS scroll-rail pattern
  on mobile, not CSS scrollbars; guard async log refreshers with a sequence number; don't delete
  the `const` lines above the row-template literals in `refreshMasterLog`/`refreshSupLog`.
- **~11 clock-outs overwritten Jun 8–10** by the old auto-clock bug (fixed in v37.1) may still
  need manual reconstruction via the edit modal — no backups on the free tier. Likely stale.
- **Deploy:** static files → Netlify (host `panoramatrack.panoramabuildingsystems.ca`). The
  Edge Function is pasted into the Supabase Dashboard by hand, not deployed from this repo.
  `payroll-template.js` is auto-generated base64 — never hand-edit.

---

# Reference & History

_Everything below is background context, kept from the former `CURRENT_STATE.md`. The
version entries are newest-first; v47.5–v49.17 are current, v44.1–v47.4 history was never
backfilled, v44.0 and earlier are the original log._

---

## 🚧 v50.0 — Estimated future days (holiday early payroll)

**Status:** coded, `node --check` + 33-assertion harness pass; committed + pushed (db0d1c5),
`migration_estimated_days.sql` run Dec 14, 2026; **not yet device-checked.** Julio's ask (Dec 14): the office wants timecards early for Christmas with
estimated times for days not yet worked, which should correct themselves once the employee
actually punches. v49.7 only covered a shift already in progress (estimated clock-out on an open
punch); there was no way to estimate a day that hadn't started, and "Add a missed punch" on a
future date made a real-looking punch that the real clock-in then duplicated.

**Design decisions (Julio):** both employees and supervisors/admin can enter them; unworked days
are flagged, not deleted; normal pay rules; always available; current pay period only.

**What shipped (code):**
- `migration_estimated_days.sql` — `punches.is_estimate` + partial index `(employee_id, clock_in)
  WHERE is_estimate`.
- `app.js` helper block after `isPendingWaive()`: `isEstimateNotWorked`, `estDayOptions`,
  `estShiftTimes`, `buildEstimateRows`, `pickEstimateForDay`, `fetchEstimateForDay`,
  `convertEstimateRow` (update guarded on `is_estimate=true`; clears auto/waive/declared-start/
  estimated-out), `estimateFlagAfterEdit`, `estimateBadgeHtml`, and the modal
  (`openEstDaysModal`/`saveEstDays`/…; markup `#est-modal-bg` in `index.html`).
- Write paths: kiosk clock-in (lookup → convert → else insert; site change → orphan status-row
  cleanup), `saveMyTcEdit` (add converts; edit keeps/clears the flag), `saveEdit` (same for
  supervisor/admin). `needsStartTimeConfirm` ignores estimates.
- Display: My Timecard card (badge + "replaced by your real times…" line), supervisor log (badge,
  `row-est`, card counts), master log (badge, preview count), admin correction modal, Submissions
  panel flag (non-blocking). Early-submit confirm wording changes when estimates are upcoming.
- Exports: `consolidatePunchesByDay` sets `hasEstDay`/`hasEstOut` (both also `hasEstimated` for
  the amber row); each PDF picks its footnote from those. Excel summary message counts estimates.
- `styles.css`: `.b-est`, `.b-estx`, `tr.row-est`, modal list styles (theme vars only).

---

## ✅ v49.21 — Company time zone, server-clock correction, pay-period DST fix

`app.js` + `index.html` + `submission-notify-edge-function.ts`; migrations
`migration_app_timezone.sql` + `migration_fix_period_start_dst.sql`. Helper block sits just above
`/* ─── Date/time helpers */`: `APP_TZ` (from `pt_settings.app_timezone` via `applySettingsRow` →
`setAppTz`, invalid/missing → `America/Edmonton`), `APP_TZ_OPTIONS` (7 Canadian zones for the
dropdown), `nowDate()` (device time + `_clockSkewMs`), `zParts` (Intl `formatToParts`, cached
formatter), `zMake` (wall time → instant, two-pass offset solve across DST, Date.UTC-style
overflow), `zSetTime`/`zAddDays`/`zStartOfDay`/`zEndOfDay`/`zDayNum`/`zFromDateStr`/`zFromInput`,
`deviceTzMatches`, `syncServerClock` (HEAD `location.pathname?_clk=` no-store, 4 s timeout, ≥60 s
skew applied, midpoint + 500 ms). `toLocal`/`toDateStr`/`roundTime`/`applySchedEnd`/
`computeStartTimeOptions`/`fmtHHMM`/start-time pickers/estimate pickers/quick-set buttons/log
ranges/Excel week grid (now `zDayNum` differences — also fixes a latent DST floor bug)/review date/
archive cutoff all converted. `getPeriodByOffset` rewritten on whole days from
`PERIOD_ANCHOR_END_DAY` (Sun May 17 2026): the old ms version put every winter period start on the
Sunday and flipped to the next period at 11 pm Sunday. Settings save retries without
`app_timezone` if the column is missing (amber warning). Kiosk `#kiosk-tz-note` refreshed by
`updateClock`. Edge Function reads `select=*` and formats its date in the stored zone.

## ✅ v49.20 — Unambiguous date readout under every clock in/out field

`app.js` + `index.html` + `styles.css`; no migration. Helpers sit right after `toLocal`
(`fmtDtReadout`, `updateDtReadout`, `setDtValue`, delegated listener). Each of the four
`datetime-local` inputs has a sibling `<div class="dt-readout" id="<input-id>-readout">`; the
readout id is always input id + `-readout`, so any future datetime-local field only needs that div
and `setDtValue` for programmatic writes. CSS: `.dt-readout` uses `var(--txt)` (dark-mode safe) and
`:empty{display:none}`. Gotcha: never set these fields with a bare `.value=` — the readout won't
refresh.

## ✅ v49.19 — Light-mode logo shown as a rounded dark card

`styles.css` + `index.html` only. The logo WebP has an opaque black background, so the 5 in-app
logo `<img>`s (kiosk, two login screens, supervisor + admin headers) carry class `pt-logo`; light /
auto-light gives them `border-radius:8px` + a soft shadow. Loading-overlay logo untouched. Proper
fix later = transparent logo with theme-swapped text (needs the original SVG/PNG).

## ✅ v49.18 — Employee "Export my timecard (PDF)" (submitted-only, phone share sheet)

`app.js` + `index.html` only; no migration, no Edge Function. New block just above
`refreshMyTcCatchupState`: `canExportMyTimecard(punches,statusRows)` (gate), `myTcPdfFilename`,
`myTcPendingWaiveInfo`, `renderEmployeeTimecardPdf(doc,o)` (own renderer — `generatePDF`/
`generateMasterPDF` untouched, so a later refactor of those onto a shared renderer is still open),
`exportMyTimecard()` (fresh fetch → gate → build → `showCustomConfirm` "ready" step) and
`shareMyTcPdf()` (`navigator.share({files})`, AbortError = cancelled, else anchor-download
fallback). Button `#mytc-export-btn` sits between the hours total and the notes box.
Design choices: build and share are two taps because share needs a fresh user gesture; pending
lunch waives show the office's (deducted) number with a `*` footnote rather than the on-screen
optimistic total; note text is read from the live textarea after flushing `saveMyTcNote()`; no
supervisor line (none on the employee side), "Employee signature" instead of approval wording.
Gotcha carried over: `pdfNoteLinesFor` takes rows shaped `{employee_id,period_start,period_end,note}`
— the export builds one such row from the textarea.

## ✅ v49.17 — Start-time flag: stop the edit bug, give supervisors visibility + a fix + a gate

**Status:** coded, `node --check` + 18-assertion harness pass, pushed to `main`, deployable — no
migration. Not yet exercised against the real UI.

**Context:** Julio's screenshots showed (1) the "fix start time" flag on an employee's My
Timecard and in the admin view but **not for the supervisor**, and (2) the flag **reappearing
after an employee manually edited a punch**. Investigated report-only first, then built all four
proposed fixes.

**Root causes:**
- *Supervisor blind spot:* `needsStartTimeConfirm` was only checked in My Timecard, the admin
  Submissions panel and the admin correction modal. The v49.3 design said "supervisor/GM
  fallback", but the Submissions panel is master-admin-only, so the supervisor half was never
  built — no flag, no fix button, and the supervisor's Send to office / Force submit gates only
  ever checked auto-clocks and waives.
- *Edit bug:* `toLocal()` (edit-modal prefill) drops seconds; stored punches keep them. v49.5's
  `clockInChanged=newIn.getTime()!==oldIn.getTime()` therefore fired on every save of a punch
  whose seconds weren't `:00` — i.e. nearly all live punches — wiping `declared_start_time` on
  *any* edit (jobsite, activities, clock-out), in both `saveMyTcEdit` and the supervisor/admin
  `saveEdit`. The v49.5 harness used whole-minute times, so it never saw it.

**Changes (`app.js`):**
- `clockInMinuteChanged(oldIn,newIn)` (minute-precision compare) replaces the ms compare in both
  edit-save paths. A genuinely moved clock-in still clears the declared start time.
- `refreshSupLog`: per-punch "⚠️ Start time?" badge, "N ⚠️ start time" in the card summary
  (`startPend`), and a "Set start" button beside Edit (`openSupStartFix` → `openStartTimeFix`,
  looked up via `_supLogEntries`, refreshes the log on done). Edit/Set-start share one flex cell.
- Gating: `supSendEmployeeToOffice` blocks with "Fix start time first"; `submitSiteToOffice` uses
  new `splitHeldByStartTime(pairs,punches)` to hold back the flagged (employee, site) pairs
  (note in the confirm text; alert if none left to send); `forceSubmitEmployee` adds start times
  to its existing "Fix these first" alert. Both send paths now load all the employee(s)' period
  punches at the relevant sites (was open-only), and fail safe with an error alert if that query
  errors rather than silently skipping the gate.
- Version badge/`app_version` → v49.17.

**Deliberately unchanged:** employee self-submit stays soft (v49.3 design — they may be
unreachable); "+ Add a missed punch" with an early time still flags (no live popup ever ran);
supervisor PDF-preview export isn't gated on it; no data repair script — wiped start times show
up flagged and are fixed with "Set start".

**Verified:** `node --check`; 18 assertions on the real extracted functions (see Active State).

---

## ✅ v49.16 — Employee notes on My Timecard (supervisor/admin visible, printed on PDFs)

**Status:** coded, `node --check` + 38-assertion harness pass, pushed to `main`. Migration run;
notes confirmed working in the live app (Nov 10, 2026).

**Context:** Julio wanted a "Notes" text entry on My Timecard so an employee can leave notes about
their timecard. Design confirmed before building: visible to supervisors and admins and printed on
the PDFs, **not** on Excel (the payroll template has no spare cell); one note per employee per pay
period; always editable (even after submit/export — it's an explanation, not payroll data).

**Storage:** new table `pt_timecard_notes` (`employee_id`, `period_start`, `period_end`, `note`,
`updated_at`; unique on `employee_id,period_start`; RLS disabled like the rest). A separate table
rather than a column on `pt_timecard_status`, which is one row per employee per period **per
jobsite** and only exists once a card is submitted. `period_end` is stored so the PDFs can find
every note overlapping an arbitrary report range.

**Code (`app.js`, `index.html`):**
- Helper block next to `setTimecardStage`: `NOTE_MAX` (500), `escHtml`, `pdfSafeText`,
  `getEmployeeNote`, `getNotesForPeriod`, `getNotesForRange`, `saveEmployeeNote`, `noteBlockHtml`,
  `pdfNoteLinesFor`, `pdfNoteReserve`. Every read degrades to "no note" on error; saves return
  `{ok,error}`.
- **My Timecard:** `#mytc-notes` box in `index.html`; `loadMyTcNote()` (called at the end of
  `openMyTimecard`, race-guarded on employee/period identity, won't overwrite text being typed) and
  `saveMyTcNote()` (on blur; skips no-op saves via `_myTcNoteSaved`; period/employee captured at
  call time so a period switch mid-save can't misfile it). The box is cleared at the top of
  `openMyTimecard` so a previous period's note never flashes.
- **Supervisor Time Log (`refreshSupLog`):** `getNotesForPeriod(statusPeriod.start)` alongside the
  status fetch; 📝 in the card header + `noteBlockHtml` at the top of the card body.
- **Admin correction modal (`refreshAdminEmpCorrect`):** note fetched in the existing
  `Promise.all`, block prepended above the punch list. **Submissions panel
  (`refreshSubmissionsPanel`):** note map fetched in the existing `Promise.all`; 📝 beside the name.
- **PDFs:** `doExport` sets `exportRange.notes` before the (sync) `generatePDF()`;
  `generateMasterPDF` became `async` and fetches at the top (its only caller is the format-picker
  button, which ignores the return). Both print "EMPLOYEE NOTES:" + wrapped lines after the
  totals/footnotes, above the signature line, and reserve the height in the page-overflow check
  (`PH-50-noteReserve`). Multi-period notes for one employee get a "Mon D - Mon D:" prefix.
- **Safety:** `escHtml` on every on-screen note; `pdfSafeText` swaps non-WinAnsi characters
  (emoji etc.) for `?` — same jsPDF font limitation as the v49.11 "⚠ → &" bug.
- Version badge/`app_version` → v49.16.

**Not built (deliberate):** a flag when a note changes after send/export, note history, notes on
Excel, per-punch notes.

**Verified:** `node --check app.js`; 38-assertion harness running the real helper block extracted
from `app.js` against a mocked Supabase client (see Active State for the coverage list). Not
exercised against the real UI/Supabase/jsPDF — layout of a long note near the signature line in
particular can't be rendered here.

---

## ✅ v49.15 — First-day-of-new-period fixes (still-clocked-in check, log default, force-submit guard)

- **Symptom (Julio, Mon Sept 21 — the first day of a new period):** the estimated-clock-out modal
  appeared while force-submitting/sending last period, for employees who had clocked in that morning.
- **Send-to-office scoping:** `submitSiteToOffice` and `supSendEmployeeToOffice` looked up open
  punches with only `.is('clock_out',null)`, with no period or site filter. Both now add
  `.in('jobsite',…)` and `clock_in` within `period.start`–`period.end`.
- **Log default:** `initLogDates` still sets Current first. Then, if today is before
  `cur.start + SUP_LAST_DEFAULT_DAYS` (2) and `supLastPeriodUnsent(activeSup.jobsites)` is
  non-empty, it switches to Last and shows a toast. The `_supPeriodSetSeq` guard (bumped in
  `setSupPeriod`) keeps it from overriding a period picked in the meantime.
- **Force submit guard:** `forceSubmitEmployee(empId, empName, skipLastPeriodCheck)`. On a
  non-Last/Prev2 view, if the employee has a last-period (emp, site) at stage `open`, it confirms
  before submitting the current period.
- **`supLastPeriodUnsent(sites, empId?)`** returns `[{empId, jobsite, stage}]` for last-period
  punches at `sites` whose status is below `sup_submitted` (no row = `open`). It returns [] on error.
- No migration. Version badge/`app_version` → v49.15.

## ✅ v49.14 — Supervisor "Updated since sent" flag also clears on an admin re-export

**Status:** coded, `node --check` + a 7-assertion harness pass, pushed to `main`, deployable — no
migration. `app.js`/`index.html` only.

**Context:** immediately after v49.13 shipped, real testing showed the fix was half-applied.
A re-export cleared the "⚠️ Updated since export" pill in the admin Submissions panel (v49.13's
`exported_at` re-stamp works), but the **supervisor** Time Log still showed "⚠️ Updated since
sent" for the same employees. Julio flagged the inconsistency.

**Cause:** the supervisor-log flag (`refreshSupLog` — both the card-level `changedSinceSent` pill
and the per-punch badge) compared each punch's `updated_at` against **`sup_submitted_at`** — when
*the supervisor* sent the site to office. v49.13's re-export re-stamps `exported_at` but
deliberately never touches `sup_submitted_at` (the supervisor didn't re-send). So from the
supervisor's row the punches were still "newer than when I sent this," forever.

**Fix (`app.js`):**
- New helper `officeSnapshotAt(statusRow)` next to `changedSince`/`anyChangedSince`: returns
  `statusRow.exported_at` when `stage === 'exported'` and it's set, else `statusRow.sup_submitted_at`.
  Reads as "the most recent point the office had a current copy of this site's punches."
- Both flag checks in `refreshSupLog` now pass `officeSnapshotAt(r)` to `changedSince` instead of
  `r.sup_submitted_at`. Before a site is exported this is identical to the old behaviour; once
  exported it compares against `exported_at`, which a re-export moves forward — so the
  supervisor's flag clears in lockstep with the admin panel's.
- `exported_at` is already present on the supervisor's status rows (`getAllStatusForPeriod` does
  `select('*')`), so no query change.
- Version badge/`app_version` → v49.14.

**Not changed:** the admin Submissions panel and correction modal already compared against
`exported_at` (that's why they cleared correctly in v49.13) — untouched. The per-punch
`isOutOfSubmission`-style "after submit" flag is still gone (v49.13). No change to what a re-export
stamps — v49.13's `exported_at` re-stamp is the mechanism this rides on.

**Verified:** `node --check app.js` + a 7-assertion harness on `officeSnapshotAt` and the
supervisor flag predicate: lit when a punch changed after send and hasn't been re-exported since;
still lit when the site was exported *before* the edit; **clears once re-exported after the
edit**; falls back to `sup_submitted_at` if `exported_at` is somehow missing on an exported row;
not lit with no change or while still at emp-stage; null row → null. **Confirmed on the live app
Sept 8, 2026** — a re-export clears the supervisor Time Log pill (and the admin panel's) for the
affected employees.

---

## ✅ v49.13 — Collapse two overlapping "after submit / changed" flags into one; re-export clears it

**Status:** coded, `node --check` + a 6-assertion harness pass, pushed to `main`, deployable —
no migration. **Verified on the live app Sept 8, 2026:** only one flag shows (no "After submit"
anywhere), and a re-export clears the admin Submissions panel pill. (The supervisor-log side of
the re-export clearing needed the v49.14 follow-up — see above.)

**Context:** Julio's screenshot showed an employee's punches carrying two red badges at once —
the v44.0 "⚠️ After submit" badge and the v49.12 "⚠️ Updated since sent" badge — because a
brand-new punch landing after the supervisor sent to office trips both: its `clock_in` is past
`emp_submitted_at` (what `isOutOfSubmission` checks) *and* its `updated_at` is past
`sup_submitted_at` (what `changedSince` checks). Second ask: after an early submit + export, when
the admin re-exports the flagged employees with their corrected data, the flag should reset — it
didn't, because re-export never re-stamped `exported_at`.

**Change 1 — removed the v44.0 "After submit" flag entirely (`app.js`):**
- Deleted `isOutOfSubmission()` and all four call sites: the per-punch badge + the `oos`
  card-summary count in `refreshSupLog`, the `oosFlag`/`'Punch after submit'` flag-part in
  `refreshAdminEmpCorrect`, and the `oosCount`/`'N punches after submit'` flag-part in
  `refreshSubmissionsPanel`. None of the removed pieces were in any `blocked`/gating expression,
  so send-to-office and override gating are unchanged — this was purely a display badge.
- The v49.12 `changedSince`/`anyChangedSince` + "Updated since sent/export" flag is untouched and
  is now the sole flag. It's a strict superset of the old one (it also catches edits to existing
  punches, e.g. an estimated punch getting its real clock-out), so nothing is lost on the
  sent/exported side.
- **Trade-off, accepted by Julio:** in the window between an employee submitting and the
  supervisor sending to office, there is no longer any flag for "employee kept working after
  handing in their card" (no `sup_submitted_at` exists yet for `changedSince` to compare against).
  Once the supervisor sends, the flag covers new punches and edits both.

**Change 2 — re-export re-stamps `exported_at` (`app.js`, `startReExport`):**
- `_pendingExportStampFn` for the re-export path was a no-op (`refreshSubmissionsPanel()` only) —
  v44.3's deliberate "rows are already 'exported', don't re-stamp". Consequence: the "Updated
  since export" flag (and the correction-modal "Changed after export" flag, and the changed-only
  re-export count) all compare `updated_at` against the *original* `exported_at` forever, so
  regenerating the file with corrected data never cleared them.
- Now it builds `{empId, jobsite}` pairs for every re-exported employee's `stage==='exported'`
  site-rows and calls `setTimecardStage(empId, period, EXPORTED, jobsite)` on each — `stage` stays
  `exported`, and PostgREST's partial upsert (the same mechanism the first-time export stamp at
  `openSubmissionsExport` relies on) leaves `emp_submitted_at`/`sup_submitted_at` intact. Applies
  to **both** re-export buttons (unconditional + changed-only). Fires only after the file actually
  generates, via the existing `_pendingExportStampFn` hook in `doMasterExcelZip()`/`generateMasterPDF()`.
- Net: a re-export now means `exported_at` = "when the current file was produced", and every
  changed-since flag for that batch goes quiet.

**Verified:** `node --check app.js`; grep sweep confirms no functional `isOutOfSubmission` /
`oosFlag` / `oosCount` / "after submit" references remain (only explanatory comments). 6-assertion
harness on the extracted stamp-pair builder: both exported site-rows of a fully-exported employee
are stamped; a not-yet-exported site-row on a mixed employee is skipped; an employee with no
exported rows / empty rows / an unknown id each yield nothing without throwing; a multi-employee
batch stamps only the exported rows across the set. Not exercised against the real UI/Supabase —
see Active State (and blocked on the fix migration regardless).

**Also committed alongside (was uncommitted in the working tree):** `migration_punch_updated_at_fix.sql`
(new) and the in-place ordering fix to `migration_punch_updated_at.sql` — both are the v49.12
post-ship SQL fix, documented under v49.12 below. `_fix.sql` was run in Supabase Sept 8, 2026.

---

## ✅ v49.12 — "Updated since submit/export" flags + changed-only re-export

**Status:** coded, verified, pushed to `main`, and deployable — `migration_punch_updated_at.sql`
has been run in Supabase (confirmed by Julio, Sept 4, 2026), backfill included.

**Context:** Julio's ask, describing the exact scenario: a timecard submitted early in a pay
period gets an estimated end time for anyone still clocked in (v49.7) and exports as preliminary
(v49.10). Those employees eventually clock out for real, and may pick up more shifts over the
weekend — but nothing in the app told a supervisor or admin that the underlying punch data had
moved since they submitted/exported it. They'd only find out by manually re-checking, or not at
all.

**Design (confirmed before building, three separate questions):**
1. **Detection mechanism** — real tracking via a new `punches.updated_at` column + DB trigger
   (chosen over a cheaper `clock_in`-only comparison, which would have missed exactly the
   scenario described: an *existing* estimated punch getting its real clock-out filled in later
   doesn't change its `clock_in`, only a true last-modified timestamp catches that).
2. **Where it shows** — supervisor log (red pill beside "✓ Sent to office") and admin Submissions
   panel (red pill beside "✓ Exported"), each compared against its own relevant timestamp
   (`sup_submitted_at` / `exported_at`) — plus, once in the weeds, a new capability: when
   re-exporting, the admin should be able to choose "only the changed employees" or "the entire
   site again," not just the one unconditional re-export that already existed.
3. **Granularity** — employee-level badge for quick scanning, plus per-punch detail in the admin
   correction modal (mirroring the existing auto-clock/waive/out-of-submission flag pattern
   there) and, as an extra (asked for explicitly), the same per-punch badge inline in the
   supervisor's own Time Log rows.

**What shipped:**
- **`migration_punch_updated_at.sql`** (new file) — `punches.updated_at timestamptz NOT NULL
  DEFAULT now()`, plus a `BEFORE UPDATE` trigger (`set_punch_updated_at()`) that unconditionally
  stamps `NEW.updated_at = now()` on every update. The trigger means **no app.js write site
  needed to change** — every existing insert/update path (clock-in, clock-out, edits, auto-clock,
  waive decisions, estimate writes) is covered automatically, with no risk of a missed call site.
  **Critical backfill included in the same file:** `UPDATE punches SET updated_at = clock_in;`
  run immediately after the column is added — without it, every pre-existing row would carry
  `updated_at = "the moment the migration ran"`, making every already-submitted/exported timecard
  in the system look like it just changed the instant v49.12 ships. See Blockers/Notes.
- **`dbRowToEntry()`** — maps the new column to `updatedAt` (a `Date`, or `null`).
- **New shared helpers** (`app.js`, next to `isOutOfSubmission`): `changedSince(punch,sinceIso)`
  and `anyChangedSince(punches,sinceIso)` — the primitive every surface below is built on.
  Deliberately distinct from the pre-existing `isOutOfSubmission`, which only catches a *new*
  clock-in landing after submission (compares `clock_in`, not last-modified) — these catch an
  *existing* punch being edited afterward too, which is the scenario that prompted this feature.
- **Supervisor log** (`refreshSupLog`): a red "⚠️ Updated since sent" pill next to the green "✓
  Sent to office" chip when any of that employee's punches at a `sup_submitted+` site changed
  after that site's own `sup_submitted_at`. The same badge repeats per-punch in the row table
  (mirroring the existing "⚠️ After submit" per-row badge) — purely informational; punches are
  already editable regardless of submission stage, so no new action was needed to make the flag
  actionable.
- **Admin Submissions panel** (`refreshSubmissionsPanel`): same red pill next to "✓ Exported",
  compared against that employee-site row's `exported_at` — computed from `sitePunches`, which
  the panel already had scoped correctly per employee-per-site.
- **Admin correction modal** (`refreshAdminEmpCorrect`): new `changedFlag` ("Changed after
  export") added to the existing per-punch flag list (unresolved auto-clock, pending waive,
  punch-after-submit, unconfirmed start-time) — same red-label rendering already there.
- **Changed-only re-export** — extends the existing v44.3 re-export flow rather than adding new
  UI surface. `showExportEmptyBreakdown()` now also computes `changedCount` (via new
  `employeeChangedSinceExport(empId,rows,allLogs,scopeType,jobsite)`, which scopes correctly to
  either the single jobsite an admin clicked "Export" on, or all sites for the "all sites"
  button) and, when `changedCount>0`, shows a second button — "Re-export N changed employees
  only" — alongside the pre-existing unconditional "Re-export N already-exported employees."
  Neither replaces the other; both stay independently available. `showExportBreakdown()` and
  `startReExport()` (new `changedOnly` param) extended to support the second button/path;
  `index.html`'s export-breakdown modal gets the matching `#eb-reexport-changed-btn` (styled
  red, `flex-wrap` added to the button row so three buttons can stack on a narrow screen instead
  of squeezing unreadable).
- Bumped version badge/`app_version` to v49.12.

**Not built (explicitly discussed, not a gap):**
- Only compares against `sup_submitted_at`/`exported_at` as designed — won't retroactively flag
  anything edited before this ships (the backfill specifically prevents that).
- The pre-existing `isOutOfSubmission` flag ("punch after submit") is untouched and still only
  catches new clock-ins by time, not edits to existing punches — this version doesn't try to fix
  that older, narrower flag, only adds the new one alongside it.

**Verified:** `node --check` on `app.js` + an 11-assertion harness against
`changedSince`/`anyChangedSince`/`employeeChangedSinceExport` (mirrored): flags a change after
the threshold, correctly doesn't flag one before it or when there's no threshold yet (not
submitted/exported), doesn't crash on a punch missing `updatedAt`, the core scenario (an existing
punch's `clock_in` predates submission but its later edit is still caught), the export-side
helper never flags a not-yet-exported employee, and per-site vs. "all sites" scoping is correct
(a change at a different site than the one being queried is correctly ignored in site-scope, but
still counted in all-sites scope). Not exercised against the real UI/Supabase — genuinely can't
be, until the migration runs. See Active State.

**⚠️ Post-ship bug found via real usage:** Julio ran `migration_punch_updated_at.sql` and
immediately saw every employee at a site flagged "⚠️ Updated since export," regardless of
whether anything had actually changed. Root cause: the migration created the trigger *before*
running its own backfill — since the trigger fires on every `UPDATE` including the backfill's
own statement, it silently overrode `SET updated_at = clock_in` and stamped every row with `now()`
instead, exactly the false-positive flood the backfill existed to prevent. Fixed two ways: (1)
new `migration_punch_updated_at_fix.sql` — disables the trigger, redoes the backfill correctly,
re-enables the trigger, run once against the already-affected production DB; (2) the original
migration file corrected in place (backfill now runs before the trigger is created) so a fresh
environment wouldn't hit the same bug — that in-place fix has no effect on a DB that already ran
the buggy version; only the `_fix.sql` file corrects already-affected data. No app.js/index.html
change — this was a SQL-only bug, nothing to redeploy. **`_fix.sql` was run in Supabase Sept 8,
2026** — the backfill is now correct and the flags are trustworthy.

---

## ✅ v49.11 — Removed the supervisor PDF checklist; fixed a jsPDF "⚠ → &" glyph bug

**Context:** a screenshot of a real supervisor PDF (Julio's own timecard) showed the amber corner
banner reading "& PRELIMINARY — SUBJECT T…" instead of "⚠ PRELIMINARY — SUBJECT TO REVISION" —
garbled text, apparently cut off. Investigating led to two separate, unrelated changes made
together: removing the confirmation checklist gating the "Preview PDF" button (asked directly),
and the actual root cause of the garbled banner text.

**Checklist removal:** `openExportConfirm()`'s chain — review gate (auto-clocked punches) → the
v49.7/v49.8 estimate modal (if needed) → duplicate-submission check
(`checkDupsAndProceed()`/`proceedSkipDups()`/`proceedIncludeDups()`) — used to funnel into
`openChecklist()`, a modal requiring 4 or 5 checkboxes ticked ("I have reviewed all employee
clock-in and clock-out times…", etc.) before `doExport()` would run `generatePDF()`. Purely a
click-through gate with no actual review happening — removed. All three former `openChecklist()`
call sites now call `doExport()` directly; `openChecklist()` and `closeConfirmModal()` are
deleted from `app.js` (including a second, redundant `closeConfirmModal()` call that was already
sitting unreachable-in-spirit at the tail of `generatePDF()` itself), `doExport()` lost its
checkbox-validation block (kept everything else — same PDF generation, same `submissions`
table writes, same preliminary-reminder `sessionStorage` logic), and the `#export-confirm-modal`
block was deleted from `index.html`. The master admin's Report-tab/Submissions-panel export was
never gated by this checklist in the first place (different flow, `showMasterReviewWarning`/
`showMasterFormatModal`) — untouched.

**jsPDF glyph bug:** jsPDF's built-in fonts (Helvetica etc., WinAnsiEncoding) don't support the
⚠ Unicode warning-sign character (U+26A0) — unlike the en/em-dashes used elsewhere in these PDFs,
which WinAnsi does support and which render fine. Rather than erroring, jsPDF silently substitutes
a wrong glyph, which is what showed up as "&". This wasn't only the one banner in the screenshot —
grepping `doc.text()` calls turned up **5 total occurrences**, including 4 introduced this session
in v49.9's overlap-flagging work (which had never been checked against a real rendered PDF until
now): the PRELIMINARY banner (pre-existing, `generatePDF()`), the overlap-row date prefix in both
`generatePDF()` and `generateMasterPDF()`, and both PDF generators' overlap footnotes. All five
replaced with plain ASCII: the overlap marker is now `!!` (double exclamation — kept distinct from
the pre-existing single `!` auto-clock marker; a row with both now shows `! !! `, still legible),
and the PRELIMINARY banner dropped the glyph entirely rather than substituting one, since amber
background + bold "PRELIMINARY" wording alone reads clearly. The apparent right-edge truncation
in the screenshot is very likely just a screenshot/viewer crop — the banner text is right-aligned
well inside the actual page margin (`ML+CW-3` on a 215.9mm-wide Letter page leaves ~17mm to the
true edge) — worth confirming against the real generated PDF now that the glyph is fixed, since
this environment can't render/screenshot a PDF directly.

**Verified:** `node --check` on `app.js`; grepped for any remaining `⚠` inside a `doc.text()` call
(none) and for any remaining reference to the removed checklist identifiers (none) after the
edit. A quick inline sanity check confirmed the `!`/`!!` marker combinations concatenate
unambiguously (auto-only, overlap-only, both). Not exercised against the real UI or a rendered
PDF — see Active State.

---

## ✅ v49.10 — Master admin PDF shows employee-estimated hours for still-open punches

**Context:** Julio: when the master admin exports to PDF, an employee who's still clocked in
exports with a blank clock-out and no hours at all — even when that employee had already given
their own rough estimate when submitting mid-shift (v49.7). The supervisor's own PDF-preview
export already handles this case (it prompts for an estimate at export time via `showEstModal`),
but the master admin's Report-tab/Submissions-panel PDF export (`openMasterExportConfirm`) has no
such prompt — by design, that path is explicitly *not* gated (admin override — see the standing
comment above `openMasterExportConfirm`), so it never had any way to backfill an open punch's
hours at all.

**Design:** keep the export ungated — no new modal, no new requirement for the admin. Instead,
automatically fall back to whatever estimate the employee already provided (`employeeEstimatedOut`)
when one exists; a still-open punch with no estimate on file exports exactly as it did before
(blank, nothing guessed). Highlight rows using an estimate and mark them preliminary, matching the
treatment the supervisor's own PDF-preview flow already has.

**What shipped (`app.js`):**
- **`generateMasterPDF()`** now builds `withMasterEstimates` — a shallow-cloned copy of `logs`
  where any still-open punch (`!l.out`) that has `employeeEstimatedOut` gets a synthetic `out`
  (and the `estimatedOut` flag, same field the supervisor's PDF-preview flow already uses) set to
  that estimate, for this PDF's rendering only. Punches that are already closed, or have no
  estimate on file, pass through completely unchanged — same object reference, not even a clone.
  **Critically this never mutates `_masterLogs`/`masterExportRange.logs`** — those are also read
  by `doMasterExcelZip()` (the real payroll file) from the same cache when generating from the
  same format-picker modal, and that path must never see a synthetic close. Excel behavior is
  untouched: it still skips still-open punches entirely, same as always.
- **Row rendering** reuses machinery that already existed in `generateMasterPDF()` for
  `hasEstimated` (amber background via `AMBER_BG`, italic "(est.)" suffix on the clock-out) —
  it simply never had estimated data reaching it before, since nothing upstream ever set
  `estimatedOut` on a master-export punch. Added a new footnote (the master PDF had none for
  this before, unlike the supervisor PDF's): *"Hours marked (est.) are still clocked in — shown
  using the employee's own estimated end time and are PRELIMINARY until they actually clock
  out."* Estimated hours now correctly flow into the printed TOTAL as well, since `paidHours()`
  treats the synthetic `out`+`estimatedOut` pair the same way it already treats the supervisor
  PDF-preview flow's synthetic estimates (skips rounding and the lunch deduction — same code
  path, `adjustedTimes()`'s `skipRounding` check).
- Bumped version badge/`app_version` to v49.10.

**Verified:** `node --check` on `app.js` + a 6-assertion harness against the extracted
`withMasterEstimates` mapping: an open punch with an estimate gets the synthetic out + flag and
the original object is provably untouched (different reference, source `.out` still `null`
afterward); an open punch with no estimate passes through as the exact same object reference (no
unnecessary cloning, no behavior change); an already-closed punch is never overridden by a stale
estimate even if one happens to still be present. Not exercised against real jsPDF output or live
Supabase data — worth a real export pass, see Active State.

---

## ✅ v49.9 — Exports stop silently summing overlapping punches; Excel-export crash fixed

**Context:** a supervisor's printed PDF timecard showed Sandy Enriquez working 18.00 hours on
Wednesday Sep 2, inside a displayed 06:00 AM–03:30 PM window (~9.5 hours) — mathematically
impossible for one continuous shift. The Master Log correctly showed the underlying cause as two
separate punches, 05:55 AM–03:15 PM and 05:58 AM–03:21 PM, three minutes apart at clock-in and six
at clock-out — almost certainly a duplicate clock-in (double-tap or a network retry that both
succeeded), not two real shifts. `consolidate()` (byte-identical, duplicated in `generatePDF()`
and `generateMasterPDF()`) groups punches by date+jobsite, takes the earliest clock-in/latest
clock-out for display, and sums `paidHours()` from every punch in the group — correct for a
legitimate gapped split shift (e.g. an unpaid errand), silently wrong when the punches actually
overlap in time, since nothing checked for that.

**Design (discussed before building, both recommended):** extend the fix to `doMasterExcelZip()`
too, since it's the actual payroll file and had *zero* visible trace of a duplicate (not even
separate rows the way the PDF/Master Log at least show). And deduplicate the two identical
`consolidate()` copies into one shared function rather than fixing each in place, removing the
risk of them drifting apart again.

**What shipped (`app.js`):**
- **New `consolidatePunchesByDay(punches)`**, replacing both local `consolidate()` copies. Same
  date+jobsite bucketing as before; within each bucket, punches are sorted by adjusted clock-in
  and checked for overlap (any punch's clock-in falling before the running-max clock-out so far).
  No overlap → merges into one row exactly as before (unchanged behavior for the common case).
  Overlap found → every punch in that bucket becomes its own row, `hasOverlap:true`, never summed
  together — the anomaly stays visible instead of being hidden behind one merged total.
- **`generatePDF()`/`generateMasterPDF()` row rendering:** overlap rows get a light-red background
  (new `OVERLAP_BG` constant) and a red `⚠` prefix on the date (mirrors the existing `!`
  auto-clock treatment — both prefixes appear together if a row is somehow both). New footnote,
  same style as the existing auto-clock one, when any row is flagged.
- **`doMasterExcelZip()`:** same overlap detection (a pre-pass grouping by
  `empId|jobsite|dateKey`) before its per-day-cell `hours+=ph` summing. The fixed payroll template
  has no spare cell to print a warning into, so an overlap still writes the summed hours (a blank
  cell isn't valid payroll input) but the affected employee names are now appended to the
  **on-screen** "Excel pack exported" confirmation message, not just a `console.warn` like the
  export's other edge-case warnings (3+ activity codes, punches outside the 14-day grid).
- **Found and fixed along the way (not part of the original ask):**
  - `doMasterExcelZip()`'s final `showNotif('✓','Excel pack exported',msg,...)` referenced `msg`
    without it ever being declared — a plain read of an undeclared identifier, which throws a
    `ReferenceError` unconditionally. Every Excel export was hitting this **immediately after the
    file had already downloaded**, meaning the success toast never appeared and — more
    importantly — the `stage='exported'` stamp a few lines later (`_pendingExportStampFn`) never
    ran either, for any Excel export including one launched from the admin Submissions panel with
    "Excel" chosen as the format. Declared `msg` properly (base message + the existing
    `overflowWarn` count + the new overlap-employee count).
  - In the *unchanged* non-overlap merge branch of the new function, the new test harness caught
    a second latent bug: if a still-open punch (still clocked in) gets merged with an earlier
    closed punch on the same day/site, the merge logic only ever widens `clockOut` toward a
    *later* value and a `null` (still-open) `out` never satisfies that comparison — so the row
    kept showing the earlier punch's real close time instead of "still in." Now tracks whether
    any punch in the merged group is open and forces `clockOut=null` for the row if so.
- Bumped version badge/`app_version` to v49.9.

**Not built (explicitly out of scope, discussed before building):** cross-jobsite overlap (same
employee, same day, two *different* sites — physically impossible but not caught, since bucketing
is still per-jobsite); a hard export-blocking gate for overlaps (kept to "never invisible," not a
blocker — matches the existing review-gate pattern being reserved for auto-clock/lunch-waive
only). Sandy's actual duplicate punch (Wed Sep 2) was manually fixed in the admin correction
modal on Sept 8, 2026 — this change made the anomaly visible, the fix was a data correction.

**Verified:** `node --check` on `app.js` + a 14-assertion harness against
`consolidatePunchesByDay()` (mirrored, with `adjustedTimes`/`paidHours` mocked as identity since
the rounding rules they apply aren't what's under test): the Sandy-shaped overlap case (2 rows,
both flagged, hours preserved but never merged into one inflated number), a legitimate lunch-break
gap (still merges, unflagged, same as before), a single punch per day (unaffected), two different
jobsites with identical overlapping times (bucketed separately, cross-site overlap correctly out
of scope), a trailing still-open punch after an earlier closed one (merges without a false-positive
overlap, and correctly shows "still in" — the second bug above, including with reversed input
order to confirm the fix doesn't depend on array order), and a 3-punch bucket where only 2 of the
3 actually overlap (whole bucket stays split rather than partially merged). Not exercised against
real jsPDF/ExcelJS output or live Supabase data — worth a real export pass, see Active State.

---

## ✅ v49.8 — Per-employee estimated clock-out (send-to-office skip + force-submit gate)

**Context:** Julio's screenshot of a real supervisor screen: Victor Manual Aguilar had already
submitted his own timecard with his own estimated end time (v49.7). Sending his timecard to
office still popped the "Employees still clocked in" modal asking the supervisor to pick a time
from scratch, as if nothing had been provided. Separately, that modal only ever had **one** time
field shared across every employee it listed — a batch send with 3 people still in would apply
the exact same estimated end time to all 3, regardless of when they actually clocked in. Tracing
it further surfaced a related gap in the opposite direction: `forceSubmitEmployee()` — the action
where a supervisor genuinely submits *on an employee's behalf* — had no estimate check at all,
even though that's the one case that should require it (it stands in for the employee's own
submit, which v49.7 already gates).

**Design (discussed before building):** send-to-office (`EMP→SUP`, FYI-only, nothing persisted)
should never make the supervisor re-enter a time the employee already gave — skip the modal
outright when every open punch is covered, and default-fill from the employee's estimate
(overridable) when it does need to show. Force-submit (`OPEN→EMP`, the supervisor acting as the
employee) is the one place that should actually require and persist an estimate, mirroring
`submitMyTimecard()`.

**What shipped (`app.js`, `index.html`):**
- **`showEstModal()`/`buildEstEmployeeList()` → per-row.** The single global `#est-time-input`
  (removed from `index.html`) is gone; `buildEstEmployeeList()` now renders one
  `<input type="time" class="est-row-input" data-punch-id="...">` per open punch, defaulting via
  new `estDefaultTimeStr(p)` — that punch's `employeeEstimatedOut` (v49.7) if set (labeled
  "Employee's estimate"), else "now" rounded to 15 min (labeled "No estimate on file"), same
  fallback as before. Each row has its own live hours preview (`estRowHours(p, timeVal)`,
  handling the overnight edge same as the PDF flow), updated by a delegated `change` listener
  keyed off `data-punch-id`. `proceedWithEstimate()` now validates and collects
  `{ [punchDbId]: 'HH:MM' }` and passes that object to `onProceed` instead of one shared string.
- **Fixed a latent rounding bug** in the "round now to nearest 15 min" fallback, caught by the
  new assertion harness while rewriting it: the old code did `m>=60?0:m` on the rounded minutes
  only, so a time like 14:53 (rounds up to the 60-minute mark) reset to `:00` **without**
  incrementing the hour — defaulting to 14:00, earlier than the actual current time, rather than
  15:00. Now just calls `Date.setMinutes(m,0,0)` and lets the `Date` object roll the overflow
  into the hour correctly.
- **`submitSiteToOffice()` / `supSendEmployeeToOffice()`** (send-to-office): now check
  `openPunches.some(p=>!p.employeeEstimatedOut)` before showing the modal at all — if every open
  punch is already covered, skip straight to the normal `confirmSubmitSiteToOffice()`/
  `confirmSendEmployeeToOffice()` dialog. Still FYI-only when the modal does show (uncovered
  punches present) — `onProceed` ignores the returned estimates, same as v49.6.
- **`forceSubmitEmployee()`** (new gate): after the existing auto-clock/pending-waive check, if
  any of the punches being forced are still open, `showEstModal()` is now required (new
  `estNoteForce(empName)` copy — "You're force-submitting this on {name}'s behalf…") and
  **persists** `estimated_clock_out` per punch on confirm — same write pattern as
  `submitMyTimecard()` (overnight-edge roll, `dbId` update, in-memory sync). The original
  `showCustomConfirm(...)` block was extracted into `confirmForceSubmit(empId,empName,openSites,
  period,periodLabel)` so both the gated and ungated paths call the same confirm step.
- **PDF-preview flow** (`openExportConfirm`) and **employee's own MyTC submit**
  (`submitMyTimecard`) — updated to read per-punch values from the new `estimates` object instead
  of one shared `timeVal`, which is a strict accuracy improvement for both (each stamped/written
  with its own estimate) with no behavior change otherwise. `exportRange.estimatedOut` changed
  from the shared time string to a plain boolean (still only ever used as a truthy gate); the PDF
  footnote text dropped the embedded specific time value since there's no longer one shared time
  to name — each row's own estimated time already appears next to "(est.)" in the CLOCK OUT
  column.
- Bumped version badge/`app_version` to v49.8.

**Verified:** `node --check` on `app.js` + a 6-assertion harness against the extracted
`estDefaultTimeStr`/`estRowHours` logic: employee estimate used as the row default; no-estimate
fallback rounds correctly including the hour-rollover case that exposed the rounding bug above;
same-day and overnight-edge hours math. The DOM wiring itself (per-row rendering, the
skip-when-covered branching, the new force-submit gate/extraction) was not exercised against the
real UI/Supabase — worth a real-device pass, see Active State.

---

## ✅ v49.7 — Estimated end time required when an employee submits while still clocked in

**Status:** coded, verified, pushed to `main`, and deployable — `migration_estimated_clock_out.sql`
has been run in Supabase (confirmed by Julio, Sept 4, 2026).

**Context:** `submitMyTimecard()` only ever gated on unresolved auto-clocked punches — an
employee could submit their timecard mid-shift with an open punch and no record of when they
expected to finish. Unlike the v49.6 submit-to-office prompt (FYI-only, supervisor/admin side),
the user wanted this one to actually persist so supervisors/admins reviewing an open punch have
some sense of what to expect, not just a confirmation gate.

**What shipped:**
- **`migration_estimated_clock_out.sql`** (new file) — `ALTER TABLE punches ADD COLUMN IF NOT
  EXISTS estimated_clock_out timestamptz;`. Nullable, purely additive, no backfill.
- **`dbRowToEntry()`** — maps it to `employeeEstimatedOut`, deliberately a distinct field from
  the transient `estimatedOut`/`out` the Preliminary-PDF flow already uses (that one flags
  `skipRounding` in `adjustedTimes()` and stands in for a synthetic close for hours math — this
  new field must never touch `out` or pay calculations; it's display-only).
- **`submitMyTimecard()`** — restructured so everything from the `beforeEnd` early-submit warning
  onward lives in an inner `proceedToSubmit()` closure. Before that, a new gate: any punch in
  `myTcPunches` with no `out` triggers `showEstModal(openPunches, onProceed, EST_NOTE_MYTC)`
  (same modal/`onProceed` machinery built for v49.6). Confirming a time writes
  `estimated_clock_out` to each open punch (handles the overnight-edge case — if the estimate is
  earlier in the clock than the clock-in, roll to the next day — same math as the existing
  PDF-flow estimate), updates the in-memory copy, then calls `proceedToSubmit()`. No open
  punches → straight to `proceedToSubmit()`, unchanged behavior.
- **Clear-on-close, everywhere a real `clock_out` gets written:** `confirmClockOut()` (normal
  kiosk clock-out) and `checkAutoServer()` (12-hour auto-clock) unconditionally null
  `estimated_clock_out` in their update payload, since they always set a real clock-out.
  `saveMyTcEdit()`/`saveEdit()` (the shared edit-punch modal) null it only when the edit itself
  sets a new `clock_out` — editing jobsite/activities on a still-open punch leaves the estimate
  alone (mirrors the v49.5 `clockInChanged` fix's spirit: don't touch a field the edit didn't
  actually make stale).
- **Display**, wherever an open punch already renders "still clocked in" / "Still in": a small
  "est. out …" (or, on the employee's own screen, "You estimated out ~…") note appended when
  `employeeEstimatedOut` is set — `renderMyTcList()`, `refreshSupLog()`, `refreshMasterLog()`,
  `refreshAdminEmpCorrect()`.

**Verified:** `node --check` on `app.js`. A 5-assertion harness against the extracted
clear-on-close payload predicate (key absent when no new clock-out is being set; present and
`null` when one is) and the overnight-edge estimate math (same-day case unchanged; an overnight
clock-in with an earlier-clock estimate correctly rolls to the next day). Not exercised against
the real UI/Supabase or the actual DB column (doesn't exist until the migration runs).

---

## ✅ v49.6 — Estimated-clock-out prompt on submit-to-office + dark-mode name fix

**Context:** the "⏱ Employees still clocked in" estimated-clock-out modal only ever appeared
from the supervisor's "Preview PDF (Preliminary)" button. Julio asked for the same prompt any
time a timecard with a still-clocked-in employee is submitted to office, not just previewed —
and separately flagged that the employee names inside that modal render as illegible black text
in dark mode.

**What shipped (`app.js`, `index.html`):**
- `showEstModal(openPunches, onProceed, note)` — generalized from a PDF-flow-only function into a
  reusable prompt: callers pass what should happen once the supervisor confirms a time
  (`onProceed`) and, optionally, context-appropriate copy (`note`). The live re-preview listener
  (fires as the time input changes) now tracks its own `_estModalOpenPunches` instead of assuming
  `exportRange.logs` exists, so it works outside the export flow too.
- `openExportConfirm()`'s existing preliminary-PDF path passes an `onProceed` that reproduces the
  exact previous behavior (stamp estimated `out` onto the in-memory logs, set
  `exportRange.estimatedOut`, continue into `checkDupsAndProceed()`) — no behavior change there.
- `submitSiteToOffice()` (batch "Submit site to office") and `supSendEmployeeToOffice()`
  (per-employee "Send to office") each now check for open punches (`clock_out IS NULL`) among the
  employees about to be sent, fetched fresh from Supabase. If any are open, the modal shows first;
  confirming just continues to the normal submit-confirmation dialog (`confirmSubmitSiteToOffice`/
  `confirmSendEmployeeToOffice`, split out of the original functions) — **purely a heads-up**,
  nothing is written to punch records, matching Julio's call on scope. Copy swapped to
  `EST_NOTE_FYI` ("nothing is saved here...") vs. the PDF flow's `EST_NOTE_PDF`, via a new
  `id="est-note"` paragraph in `index.html` so the modal's explanation stays accurate per context.
- `buildEstEmployeeList()`'s per-employee name `<span>` now sets `color:var(--txt)` — previously
  unstyled, so it fell back to browser-default black, invisible against the dark background (the
  standing dark-mode gotcha: every injected text element needs an explicit `--txt*` color).

**Verified:** `node --check` on `app.js`. This is DOM-driven UI wiring (modal show/hide, event
listeners, live DB queries for open punches) with no pure-logic core to extract into an assertion
harness the way `needsStartTimeConfirm`/the catch-up predicate were — not exercised against the
real UI/Supabase here. Worth a real-device pass: trigger both submit-to-office paths while
someone's clocked in, confirm the prompt appears and names read correctly in dark mode.

---

## ✅ v49.5 — Fix: any punch edit silently cleared a resolved start-time confirmation

**Context:** while investigating a report that two employees' (Sandy Enriquez, Victor Manual
Aguilar) "unconfirmed start time" flags (v49.3) persisted on the Submissions panel and admin
correction modal even though the flag had disappeared from their own (already-locked) My
Timecard screens, traced `saveMyTcEdit()` and the shared supervisor/master `saveEdit()` to always
writing `declared_start_time: null` on every save — regardless of whether the clock-in time
itself changed. Editing just the jobsite, activities, or clock-out on an already-`declared_start_time`-resolved
punch would silently wipe that resolution and re-flag it, with no indication anything regressed.
(In Sandy/Victor's specific case, the persisting flag turned out to be v49.3's lock-suppression
working as designed rather than this bug — see the v49.4-adjacent write-up — but this bug was
real and independently worth fixing.)

**What shipped (`app.js`):** both `saveMyTcEdit()` and `saveEdit()` now compare the new clock-in
against the punch's previous clock-in (`newIn.getTime()!==oldIn.getTime()`) and only include
`declared_start_time: null` in the update (and only null the in-memory `declaredStart`) when the
clock-in actually moved.

**Verified:** `node --check` on `app.js` + a 4-assertion harness against the extracted
`clockInChanged` predicate: unchanged clock-in with other fields edited → no reset key in the
update payload; genuinely changed clock-in → reset present and `null`; a new `Date` object
representing the same instant (not the same reference) → correctly still "unchanged" via
`getTime()`, not object identity.

---

## ✅ v49.4 — Fix: supervisor-employee "Unsubmitted timecard" banner stuck forever

**Context:** Julio reported his own My Timecard kept showing an amber "⚠️ Unsubmitted timecard
for Aug 10 – Aug 23, 2026" banner (and the matching PIN-entry popup) even though every punch in
that period showed a "Submitted" badge and the submit bar showed "✓ Submitted." Pulling back and
resubmitting had no effect.

**Root cause:** the v45.0 catch-up check (`refreshMyTcCatchupState`) decided "still needs your
action" using the *same* threshold as the myTcLocked edit-safety-net: `TC_STAGE.EXPORTED` for
supervisor-employees (`dept==='Supervisor'`), `TC_STAGE.SUP` for everyone else. But `EXPORTED` is
stamped only by the admin Submissions-panel export flow (`openSubmissionsExport`) — the older,
still commonly-used Report-tab export (`doMasterExcelZip`/`generatePDF` via the Report tab) never
touches `pt_timecard_status` at all (a documented, deliberate gap from v44.0). So for a
supervisor-employee, the banner could only ever clear via an admin action outside their control,
one that may never happen for a given period if payroll was run through the Report tab instead —
no amount of pulling back/resubmitting could fix it. Regular employees never hit this because
their threshold (`sup_submitted`) is reached by their own submit.

**What shipped (`app.js`):** `refreshMyTcCatchupState()` now decides catch-up-needed purely on
"have you submitted yet" — `TC_STAGE.SUP`, for everyone, dropping the `isSupEmp`/`lockThreshold`
branch entirely. The separate edit-lock/pull-back safety net (`myTcLocked` in `openMyTimecard()`,
and `renderMyTcSubmitBar()`'s site categorization) is unchanged and still uses `EXPORTED` for
supervisor-employees — a supervisor-employee can still pull back and correct a submitted-but-not-
yet-exported period, exactly as before; they just no longer get nagged about it as "unsubmitted."
Also synced the `app_version` backup-payload constants (two spots in `app.js`, stuck at `v48.0`
since that version shipped) and the `index.html` version badge up to `v49.4`.

**Verified:** `node --check` on `app.js` + an 8-assertion harness against the extracted catch-up
predicate, covering: regular employee at SUP/OPEN (unchanged both ways), supervisor-employee at
SUP-but-not-exported (the actual bug — now correctly `false`), supervisor-employee at
EXPORTED/OPEN (unchanged both ways), a worked site with no status row at all (unchanged, still
flags), and two multi-site cases (one open blocks, all-submitted clears). Not exercised against
the live UI/Supabase — see Active State for the two ways to confirm it resolved for Julio.

**Not built:** the underlying Report-tab-vs-Submissions-panel export divergence that created the
opportunity for this bug is still open — see Blockers/Notes.

---

## ✅ v49.3 — Flag + fix punches that missed the scheduled-start selection popup

**Context:** Julio found a real employee whose Thu/Fri hours looked short — traced to the
scheduled-start popup (v48.0) never getting answered for those two punches (both 6:51 AM
clock-ins, 9 minutes before the 7:00 standard start), so they fell through to plain 15-minute
rounding (6:45) instead of the intended 7:00 credit. Root cause: the popup is coded as a forced,
no-dismiss choice, but it only ever fires once, in the ~600ms right after a *live* clock-in —
since every employee here uses a personal phone rather than a shared kiosk, backgrounding the
app or locking the phone in that window silently skips it with no second chance, no matter how
"forced" the popup itself is once it's actually showing.

**Design agreed (discussed before building):**
- **My Timecard (employee):** soft flag only, not a submit-blocker — the employee may be unable
  to act on it (gone, unreachable), so a hard block with no fallback would leave that timecard
  stuck. Fix is one tap away as long as the punch isn't locked yet.
- **Submissions panel (supervisor/GM):** blocks send-to-office, same tier as an unresolved
  auto-clock or a pending lunch waive — this directly affects paid hours, so it shouldn't be
  possible to miss. Unlike the softer flags, this one always has a fallback fix path (below), so
  blocking doesn't strand it the way a block with no resolution would.
- **Resolution:** a dedicated "set start time" action, not the general edit-punch flow — writes
  `declared_start_time` directly without touching the raw clock-in, so the true punch (and the
  Paid-vs-Actual transparency from v48.1) isn't overwritten just to fix a credit calculation.

**What shipped (`app.js`):**
- **`needsStartTimeConfirm(entry)`** (next to `computeStartTimeOptions`) — true when a punch's
  raw in-time was early enough to have needed a selection (same check the live popup uses) but
  `declaredStart` was never saved. Note: `computeStartTimeOptions` always includes the standard
  time as an option for *any* early punch, regardless of grace — grace only prunes which earlier
  sub-options (6:00/6:30) also show alongside it — so this can flag punches only a couple minutes
  early too, not just clearly-early ones like the 6:51 case that prompted this. Worth watching
  once this ships whether that surfaces more instances across the roster than expected; see
  "Worth watching" below.
- **`openStartTimeFix(entry, onDone)` / `selectStartTimeFix(hhmm)`** — a new, separate retroactive
  picker reusing the same modal markup as the v48.0 live popup, but deliberately its own
  context/handler pair: the original `showStartTimeModal()`/`selectStartTime()` chains into the
  Corfix safety reminder afterward, which only makes sense right after a live clock-in, not when
  fixing a past punch. Callers pass their own refresh callback.
- **My Timecard (`renderMyTcList`):** punch cards now show an amber "⚠ Confirm your start time"
  banner with a "Fix" button when `needsStartTimeConfirm` is true AND the punch isn't locked yet
  (`!punchLocked`) — once locked, it's out of the employee's hands and becomes the supervisor/
  GM's problem instead. `openMyTcStartFix(dbId)` looks the entry up the same
  `String(...)===String(...)` type-safe way `openMyTcEdit` already does.
- **Submissions panel (`refreshSubmissionsPanel`):** new `unconfirmedCount` per site/employee,
  added to `flagParts` ("N unconfirmed start times") and folded into the existing `blocked`
  boolean alongside `autoCount`/`waiveCount` — so it also gates the amber "Override" button the
  same way an unresolved auto-clock already does (shows "Fix punches first" instead).
- **Admin correction modal (`refreshAdminEmpCorrect`):** per-punch flag added to the existing
  three (auto-clock/waive/out-of-submission), plus a dedicated amber "Set start" button next to
  the existing "Edit" button when flagged. `openAdminStartFix(dbId)` looks the punch up from a
  new `_adminCorrectEntries` list (populated on each modal refresh) and, on selection, refreshes
  both the modal and the Submissions panel underneath so the block clears immediately.

**Verified:** `node --check` on `app.js` + a 9-assertion harness on `needsStartTimeConfirm()`
covering: the real 6:51/grace-5 scenario from Julio's screenshots (needs confirm), a 6:57
punch (also needs confirm, once grace was understood correctly — see harness comment for why),
exactly-on-time and late punches (never need confirm), an already-resolved `declaredStart`
(never re-flagged), a punch within grace of an *early* band, the feature toggled off entirely,
and null/missing-field inputs handled defensively.

**Known limitation, not built:** the retroactive fix modal (`openStartTimeFix`) has no cancel
button — it reuses the v48.0 live-popup markup, which is intentionally forced/no-dismiss for
its original context (right after a live clock-in). For the two new retroactive contexts (My
Timecard "Fix", admin "Set start"), that means clicking the button by mistake currently commits
to picking *some* time rather than allowing a backout. Worth adding a context-specific Cancel
option if this trips anyone up in practice.

**Worth watching:** because any early clock-in (even a couple minutes) technically "needed" a
selection per the existing v48.0 logic, this flag may surface more instances across the roster
than just the one employee/two days that prompted this — worth keeping an eye on volume once
live, in case the grace-window behavior itself is worth revisiting separately.

---

## ✅ v49.2 — Restored: iPhone Dynamic Island safe-area fix on My Timecard

**Context:** Julio noticed My Timecard had reverted to painting under the Dynamic Island again on
notch iPhones — the same issue originally fixed in v47.5 (July 10). Confirmed via
`conversation_search` against past sessions: the v47.5 fix changed `#screen-mytc`'s top padding
from a flat `1.75rem` to `max(1.75rem, calc(env(safe-area-inset-top) + 8px))`. Checked this
session's `index.html` and the `env()`/`max()` part was completely gone — back to the plain flat
value. This wasn't touched in any session working on this project's memory/history — the
reversion happened at some point between v47.5 and the v48.0 files first uploaded to this
project's session; exactly when/how isn't known.

**What shipped (`index.html`):** `#screen-mytc`'s inline style restored to the exact v47.5 fix:
`padding:max(1.75rem, calc(env(safe-area-inset-top) + 8px)) 1rem 40px;`. On non-notch devices
`env(safe-area-inset-top)` resolves to `0`, so `max()` keeps the original `1.75rem` — zero visual
change there. On notch devices (Dynamic Island / older notch), the header drops below the
island/status bar with an 8px gap.

**Verified:** Direct diff against the exact fix text recorded in the v47.5 session summary —
this is a single CSS value, not logic, so no harness applies. Worth Julio doing a quick visual
check on an actual notch iPhone (or Safari's device simulator) to confirm, since this
environment can't render/screenshot the app itself.

**Not built / still deferred:** the "known latent" issue flagged back in v47.5 is still open —
the same flat inline-padding pattern exists on every other `.screen` and on fixed-overlay
modals, none of which are safe-area-aware yet. An app-wide pass is tracked in "On the horizon."
Given this session's discovery that a *targeted* fix can silently revert without anyone noticing
until a real device hits it, worth considering doing the full pass sooner rather than later —
one consolidated change is easier to verify stayed intact than a lone one-off on a single screen.

---

## ✅ v49.1 — Submission notifications: Edge Function + trigger wiring (part 2 of the feature)

**Context:** Continuation of v49.0 (settings foundation). This part adds the actual Edge Function
that sends the email via Resend, and wires it into the three action handlers identified in the
v49.0 entry. Full design reasoning (trigger choice, batching, why the admin override is
excluded, the supervisor-self-submit edge case) is documented there — not repeated here.

**What shipped this session:**
- **`submission-notify-edge-function.ts`** (new file, delivered separately — not part of the app
  bundle, meant to be pasted into the Supabase Dashboard) — a Deno Edge Function that:
  - Accepts `{ supervisorName, periodLabel, items: [{employeeName, jobsite}] }` via POST.
  - Reads `submit_notify_enabled`/`submit_notify_emails` from `pt_settings` on every call (via
    the auto-injected `SUPABASE_URL`/`SUPABASE_SERVICE_ROLE_KEY`, using the REST API directly —
    no supabase-js import needed) — so toggling the setting takes effect immediately, no
    redeploy required.
  - No-ops cleanly (200 response, `sent:false`) if disabled, no recipients configured, or an
    empty items array — never errors out for these expected non-send cases.
  - Groups items by jobsite, builds a subject line (single site vs "+N more"), and an HTML body
    listing employees under each jobsite heading. All interpolated values are HTML-escaped.
  - Sends via `POST https://api.resend.com/emails` using the `RESEND_API_KEY` secret (never
    hardcoded — must be set directly in Supabase, since this file may end up in GitHub).
  - From address: `PanoramaTrack <alerts@notify.panoramabuildingsystems.ca>` (the verified Resend
    sending domain from v49.0).
  - Handles CORS (OPTIONS preflight) so it can be called directly from the browser via
    `sb.functions.invoke(...)`.
  - Genuine failures (missing secrets, Resend API errors, pt_settings read failures) return
    non-200 so they show up properly in Supabase's function logs; expected no-send cases return
    200 so they don't look like errors.
- **`app.js` — new `notifySubmission(items, supervisorName, periodLabel)` helper** (placed right
  after `setTimecardStage()`), a thin fire-and-forget wrapper around
  `sb.functions.invoke('submission-notify', {...})`. Never awaited by callers; any failure is
  caught and only `console.warn`'d — per the agreed rule, a notification failure must never
  block or surface as an error on the supervisor's actual submission.
- **Wired into all three trigger points, none into the admin override:**
  1. `doSubmitSiteToOffice` (supervisor batch send) — builds items only from pairs that actually
     succeeded (zips `readyPairs` against the `results` array), looks up each employee's name
     from the `employees` array (falls back to `'Unknown'` rather than crashing if not found),
     supervisor name from `activeSup.name`.
  2. `supSendEmployeeToOffice` (supervisor per-employee send) — only reached on full success
     (partial failure returns earlier, before the notify call, matching the function's existing
     early-return pattern for partial failures).
  3. `submitMyTimecard`'s supervisor-self-submit branch — gated on `isSupEmp` so regular
     employees (who only ever reach `emp_submitted` here, never `sup_submitted`) never trigger a
     notification; only a supervisor's own bypass-straight-to-office submission does.

**Verified:** `node --check` on `app.js`. The Edge Function was syntax/type-checked with `tsc`
against a minimal ambient `Deno` global shim (zero errors) — Deno's actual runtime isn't
available in this environment, so this catches syntax/type mistakes but isn't a substitute for
testing the deployed function directly. An 8-assertion harness verifies the item-building/
filtering logic used in all three wiring points (success/failure zipping in the batch path,
unknown-employee-id fallback, per-employee and self-submit item shapes, and the
`notifySubmission` empty-array no-op guard) — all against extracted/mirrored logic, since the
real functions depend on live Supabase and DOM state that can't be exercised outside the app.

**Not built yet — remaining steps, all on Julio's side:**
1. In the Supabase Dashboard: Edge Functions → New Function → name it `submission-notify` →
   paste in `submission-notify-edge-function.ts` → Deploy.
2. Add the `RESEND_API_KEY` secret (Function Secrets, or Project Settings → Edge Functions →
   Secrets). The key was provided in an earlier session message — not stored in any delivered
   file.
3. Turn on "Submission notifications" in the app's Settings screen and enter the GM's (and any
   other) recipient email(s) — the toggle and field were built in v49.0 but nothing was sending
   until this session's Edge Function existed to receive the call.
4. End-to-end test: have a supervisor send a real (or test) timecard to the office and confirm
   the email arrives. Worth checking the Edge Function's logs in the Supabase Dashboard the
   first time, in case anything about the deployed environment differs from what was
   syntax-checked locally.

---

## 🚧 v49.0 — Submission notifications: settings foundation (part 1 of the feature)

**Context:** GM asked to be emailed whenever a supervisor submits timecards to the office, so he
knows work is coming in for export without having to check the app. Worked through the design
with Julio step-by-step before building anything (see decisions below) — this entry covers only
the first build increment (settings/storage); the Edge Function and trigger wiring are separate,
not-yet-built pieces tracked in "On the horizon."

**Design decisions, confirmed:**
- **Channel:** Email via Resend (not Microsoft 365 — Panorama's M365 admin was hesitant about
  registering an Azure app for this purpose). Sending domain: `notify.panoramabuildingsystems.ca`
  — a dedicated subdomain, not the root domain (which carries M365's SPF/DKIM) and not
  `panoramatrack.panoramabuildingsystems.ca` (which already has a CNAME to Netlify for app
  hosting — DNS doesn't allow a TXT/MX record to coexist with a CNAME at the same hostname, so
  that hostname was never usable for this regardless of the M365 question). **Domain is verified
  in Resend as of this session.**
- **Trigger:** Fires on the *action*, not on full jobsite completion — i.e. the moment a
  supervisor sends timecards to the office, not once every employee at a site has been submitted.
- **Frequency:** Real-time, one email per action (not a daily digest).
- **Recipients:** Stored in `pt_settings` (not hardcoded as an Edge Function secret), editable
  from the Settings screen, comma-separated for multiple addresses — built this session.
- **Which actions count (4 total call sites, all funnel through `setTimecardStage(...,TC_STAGE.SUP,...)`):**
  1. Supervisor batch "submit site to office" (`submitSiteToOffice` → `doSubmitSiteToOffice`,
     ~line 2128) — **notifies**. Can span multiple jobsites in one action if the supervisor
     manages more than one site.
  2. Supervisor per-employee send (`supSendEmployeeToOffice`, ~line 2258) — **notifies**.
  3. Admin override (`adminOverrideSite`, ~line 4680) — single employee/site, bypasses both the
     employee submission and supervisor review steps entirely — **does NOT notify**. If the
     admin/GM is the one pulling a card to export, they don't need to be told about their own
     action.
  4. **A supervisor-employee submitting their own timecard** (`submitMyTimecard`, ~line 1237) —
     already skips `emp_submitted` entirely for any employee with `dept==='Supervisor'` (v46.0
     behavior, confirmed unchanged this session — "As a supervisor, this goes straight to the
     office once you submit"), regardless of whether that supervisor is actually supervising the
     site they worked or just working it as a regular employee that day (raised via two real
     examples — a supervisor covering un-supervised sites, and a supervisor working as a regular
     employee on someone else's site — both confirmed to already behave this way). **This
     notifies too.**
  - Net: 3 of the 4 paths to `sup_submitted` trigger a notification; only the admin override is
    silent.
- **Batching:** One email per action, not one per employee/row. The low-level
  `setTimecardStage()` function writes one status row per employee (so a 6-person batch send is 6
  DB writes) — hooking the low-level function would cause a burst of separate emails per batch.
  Instead, the notify call must be hooked at the **three action handlers** listed above (after
  their `Promise.all(...)` of stage changes succeeds), building one combined summary per action
  from whichever employees/jobsites were actually included in *that* pass. Confirmed self-
  exclusion behavior: `readyPairs`/`sendable` in the supervisor batch/per-employee paths only
  ever include rows still at `emp_submitted` — a supervisor's own row (already elevated straight
  to `sup_submitted` via path 4) is automatically excluded from later batch emails without any
  special-casing needed, since it's simply no longer in the "still waiting" set the batch action
  operates on.
  - Straggler passes get their own separate email — e.g. a batch of 5 followed later by a
    catch-up pass that picks up 2 more sends a second email for just those 2.
- **Failure handling (not yet built, but agreed):** the Edge Function call must never block or
  fail the actual submission — if Resend is briefly down, the supervisor's action still succeeds
  normally; the notification failure should log quietly, not surface as an error to the
  supervisor.
- **Email content (drafted, not finalized):** subject + body listing jobsite(s), pay period,
  supervisor name, and the employee(s)/site(s) included in that action.

**What shipped this session (`app.js`, `index.html`, `migration_submit_notify.sql`):**
- New `pt_settings` columns: `submit_notify_enabled` (boolean), `submit_notify_emails` (text,
  cleaned comma-separated string).
- New Settings screen section ("Submission notifications") — enable checkbox + recipient email
  field, following the existing settings-section pattern (Scheduled-start, lunch deduction, etc).
- `parseNotifyEmails(raw)` helper — splits/trims/dedupes (case-insensitive) the comma-separated
  input, loosely validates each entry as an email shape, returns `{clean, invalid}`. On save,
  invalid-looking entries are dropped from what's stored and surfaced as a non-blocking amber
  warning message (the settings save itself still succeeds).
- `APP_SETTINGS`/`applySettingsRow()` extended with `submitNotifyEnabled`/`submitNotifyEmails` —
  folded into the existing single-row `pt_settings` load/save cycle for simplicity, even though
  (unlike the rest of `APP_SETTINGS`) these aren't pay-rule fields — the Edge Function (not yet
  built) will read them directly from Supabase rather than via the client's `APP_SETTINGS` object.

**Verified:** `node --check` on `app.js` + an 8-assertion harness on `parseNotifyEmails()`
covering: basic comma-separated parsing, whitespace trimming, empty string, trailing/empty
entries dropped, invalid entries flagged without crashing, case-insensitive dedupe (first casing
kept), single-entry input, null/undefined input.

**Not built yet — next steps:**
1. The Supabase Edge Function itself — calls Resend's API using `RESEND_API_KEY` (Resend API key
   was provided this session; **not stored in any file** — it must be added directly in Supabase
   as an Edge Function secret when the function is deployed, never committed to GitHub).
2. Wiring the three trigger points (`doSubmitSiteToOffice`, `supSendEmployeeToOffice`,
   `submitMyTimecard`'s supervisor-bypass branch) to call the Edge Function after a successful
   send, each building its own one-action summary.
3. Julio deploys via the **Supabase Dashboard's built-in Edge Function editor** (confirmed this
   session — no CLI use), and sets `RESEND_API_KEY` as a secret there.
4. Finalize exact email subject/body wording.

---

## ✅ v48.1 — My Timecard transparency: day-grouped Paid vs Actual times

**Context:** Julio's ask — employees should be able to see both their actual clocked in/out
times and the rounded/credited/selected times used to calculate paid hours, side by side, with
the calculated time bolder and the actual time visually secondary, plus a daily total so the
picture is grouped by day rather than a flat punch list. Confirmed design choices (asked as
numbered options, Julio picked per-item):
1. Show both Paid and Actual lines always, even when identical — consistent UX over minimalism.
2. Show a day total even on single-punch days — consistent grouped-by-day layout.
3. Show the lunch deduction as a note next to the day total when it applies.
4. An open punch (not yet clocked out) should already show what its rounded/declared-start time
   will settle to on the Paid line — only the out side is genuinely still pending.

**Bug found and fixed along the way:** `adjustedTimes()` only resolved (rounded, or honored a
declared start) the "in" side of a punch *after* confirming a clock-out existed — so an open
punch's in-time stayed completely raw until the employee clocked out, even though the eventual
rounded/declared value is already fully determined by the in-punch alone. Restructured so the
"in" side is resolved up front regardless of whether `out` exists yet; the "out" side is
unaffected and still `null` until a real clock-out happens. Synthetic (auto-clocked/estimated)
punches continue to skip all rounding on both sides, unchanged. This is a fix in the shared
pay-rule engine, so it also cleans up the day-view "clock in" time for an employee's still-open
punch anywhere else `adjustedTimes()` feeds a per-day rollup (Master Log Report / Excel Pack
`consolidate()`), not just My Timecard — flagged here since it wasn't the original target but is
the same underlying computation.

**What shipped (`app.js`):**
- `adjustedTimes()` reworked (see bug note above) — behavior for closed, non-synthetic punches is
  unchanged; only the open-punch in-time and the (unused elsewhere) synthetic-open case changed.
- New `myTcDayHours(punches)` helper — per-day paid vs. raw (pre-lunch-deduction) hour totals,
  plus an `anyOpen` flag. Pending lunch-waive punches are counted as-if-approved, mirroring the
  existing `myTcRunningHours()` pattern, so the day total stays consistent with the period total
  shown above the list.
- `renderMyTcList()` restructured: punches are bucketed into calendar-day groups (single pass,
  relying on the existing clock_in-descending fetch order so same-day punches are contiguous).
  Each day gets a header showing the date, the day's paid-hours total, a `−Xm lunch` note when
  the lunch deduction applied that day, and `still open` when a punch in that day hasn't been
  clocked out yet. Each punch card now shows a bold **Paid: in → out · X.XXh** line (using
  `adjustedTimes()` + `paidHours()`) above a smaller, dimmer **Actual: in → out** line (raw
  `e.in`/`e.out`) — replacing the old single "In: … → Out: …" line and the redundant per-punch
  date header (now covered by the day-group header instead).

**Verified:** `node --check` on `app.js` + a 27-assertion logic harness covering:
- `adjustedTimes()`: rounding disabled passthrough (regression), open punch with rounding
  (new behavior — in gets rounded), open punch with a declared start (declared value used
  as-is, unrounded), open + synthetic (defensive edge case — stays raw), closed + rounding
  (regression), closed + declared start (regression), closed + synthetic (regression, both
  sides raw), sched-end credit still applies normally on a closed punch (regression).
- `myTcDayHours()`: single punch under lunch threshold (raw===paid), single punch over
  threshold (30-min gap surfaces correctly), multi-punch day with one open punch (paid total
  excludes the open one, `anyOpen` true), pending lunch-waive counted as approved without
  mutating the stored `lunchWaived` flag.
- Day-grouping bucket logic (extracted standalone): 3 punches spanning 2 calendar days group
  correctly (2 in today's group, 1 in yesterday's), preserving arrival order within each group.

**Not built / deferred:** "why" explanatory tags next to the Paid line (e.g. "(rounded)",
"(you selected 7:00 start)") — Julio went with the simpler bold/dim contrast for v1; can add
later if employees are still confused by the two numbers.

---

## ✅ v48.0 — Scheduled-start selection + clock-out credited-time popup

**Context:** GM/Julio edge-case discussion — ~95% of employees have a 7:00 AM standard start, but
routinely punch in earlier while waiting around before their shift actually begins. A few
employees are supervisor-approved to genuinely start at 6:00 or 6:30. Unlike the existing
scheduled-**end** credit (one fixed time, applied silently to everyone), mornings have multiple
legitimately-valid start times, so this asks the employee rather than guessing.

**Scheduled-start selection popup:**
- New pay-rule engine piece: `computeStartTimeOptions(punchIn)` (`app.js`, next to
  `adjustedTimes`) — returns the ascending list of start-time options to offer, or `null` if no
  popup should show. Confirmed exact bands (grace=5, inclusive boundary — see harness below):
  - Before 6:06 AM → `[06:00, 06:30, 07:00]`
  - 6:06 AM – 6:35 AM → `[06:30, 07:00]`
  - 6:36 AM – 6:59 AM → `[07:00]`
  - 7:00 AM or later → no popup
  - Each early time independently drops off `grace` minutes after its own mark — not a single
    global cutoff.
- Configurable via new **Scheduled-start selection** Settings section (mirrors the existing
  Scheduled-end credit section): enabled toggle, standard start time, two early option times,
  grace period in minutes. Defaults match the confirmed bands (7:00 / 6:30 / 6:00 / 5 min grace)
  but nothing is hardcoded — Julio can retune later without a code change.
- **Flow (`submitPin()`):** clock-in → (if options returned) **"What time are you starting
  work?"** modal, large buttons, forced choice (no dismiss — this is payroll data) → selecting an
  option writes `declared_start_time` on the punch (raw `clock_in` is never touched, same
  principle as the lunch deduction) → **then** the Corfix safety reminder fires. If no popup is
  needed, flow is unchanged (straight to Corfix, same as before).
- **Explicitly reordered per Julio's call:** safety reminder now always comes *after* the
  start-time question, not simultaneously.
- `adjustedTimes()` now uses `entry.declaredStart||entry.in` for the "in" side, and — when a
  declared start exists — **skips rounding it** (it's already a clean, deliberately-chosen mark,
  not a raw punch needing normalization). A declared start is honored even on an otherwise
  auto-clocked entry (auto-clock only means the *out* side was synthetic; the declared start is
  still real data from the employee's actual clock-in).
- `dbRowToEntry()` maps the new `declared_start_time` column → `entry.declaredStart` everywhere
  punches are loaded (Master Log, Supervisor Log, My Timecard, admin correction modal, exports —
  all flow through `paidHours()`/`adjustedTimes()` automatically).
- **Staleness guard:** editing a punch's raw clock-in via the admin/supervisor edit modal
  (`saveEdit()`) or an employee's own My Timecard edit (`saveMyTcEdit()`) now clears
  `declared_start_time` — prevents a stale declared value from silently overriding a legitimate
  correction to the raw time.

**Clock-out credited-time popup:**
- Found the underlying gap while discussing this: `confirmClockOut()`'s toast showed the **raw**
  punch-out time, never what the employee would actually be paid to after rounding/schedule
  credit — e.g. a 3:07 PM punch showed "Punched out at 3:07 PM" even though paid hours reflected
  3:00 PM, with zero indication of the discrepancy.
- `confirmClockOut()` now compares `adjustedTimes(entry).out` (credited) against the raw punch,
  and only when they differ by ≥60 seconds (avoids noise from sub-minute artifacts), shows a new
  modal — large text, "You're clocked out at [credited time]", with the raw punch time noted
  smaller underneath — instead of the plain toast. When they match, the existing toast is
  unchanged (no new information to add, no extra tap).
- Deliberately **not** a selection popup like the morning one — there's only one scheduled end
  time (no per-employee exceptions the way mornings have), so there's nothing to choose between;
  this is purely informational.

**Verified:** `node --check` on `app.js` + two logic harnesses (28 assertions total):
- 19 assertions on `computeStartTimeOptions()` covering every confirmed band boundary
  (including the exact 6:06/6:36 transition minutes), the disabled-feature case, and a
  zero-grace edge case that caught a real off-by-one (see below).
- 9 assertions on `adjustedTimes()` covering declared-start bypassing rounding, an auto-clocked
  entry still honoring a real declared start, an open punch with no declared start, and the
  clock-out popup's difference threshold (rounds-down case, exact-match case, sub-minute noise
  case).

**Bug caught during testing (fixed before delivery):** the first implementation used a strict `<`
comparison with a 6-minute grace default. Testing a grace=0 edge case exposed that this excluded
the exact checkpoint minute itself (punching in at *exactly* 6:00 would have shown the popup
without 6:00 as an option) — a real off-by-one, not just an edge-case curiosity. Fixed by
switching to an inclusive `<=` comparison with grace=5 (matching Julio's own "5 min grace"
wording) — produces the identical confirmed band boundaries while correctly treating landing
exactly on time as never "late," even at zero grace.

**Not built:** per-employee approval enforcement for the early options — Julio explicitly chose
the simpler approach (all employees see the same bands based on punch-in time, honor system for
who's actually authorized to be there early), not a per-employee allow-list.

---

## ✅ v47.8 — Report tab query bound + Archive old punches (Part C, reframed)

**Context:** Julio's underlying goal for "database wipe" (from the original 4-part Database
Maintenance request) was keeping the DB small enough for Supabase's free tier and keeping the app
fast — not a general-purpose nuke-any-table tool. Investigated both goals before building:

- **Supabase free tier (verified July 2026): 500 MB total database size**, shared across the
  whole project — and this project already shares its budget with at least one unrelated app (the
  `orders` table found during the FK constraint check isn't part of PanoramaTrack's schema, same
  pattern as the earlier `pt_settings` naming collision).
- **Growth math:** `employees`/`jobsites`/`departments`/`activities` are static — a few hundred
  rows total, ever. They don't meaningfully affect size and were dropped from this effort
  entirely. `punches` is the only table with real compounding growth (~50-100 employees × ~2
  punches/day × ~250 workdays ≈ 25-50k rows/year, roughly 10-15 MB/year) — years away from being
  an emergency at this employee count, but the actual lever worth building.
- **Found a real, already-existing performance issue** unrelated to total data volume:
  `getMasterLogFiltered()` (the Report tab query) had no fallback when its date fields were empty
  — an admin manually clearing the native date-input controls would trigger a full unfiltered
  `punches` fetch, every time, regardless of table size. This was the more direct threat to "bog
  down loading of the app" than data volume itself.

**What shipped:**
- **`getMasterLogFiltered()`** — if the "from" date is missing (to being missing is fine, it's
  naturally bounded by "no future punches exist"), falls back to a 1-year lookback instead of
  fetching the entire table, and writes the fallback dates back into the visible `#m-log-from` /
  `#m-log-to` fields so the UI honestly reflects what's being queried rather than showing blank
  dates with silently-limited results.
- **Archive old punches** (`archiveOldPunches()` / `doArchivePunches()`, new section in the
  Database Maintenance modal, below Backup) — replaces the earlier "wipe Punches" checkbox idea.
  Pick a cutoff date → previews the count → `showCustomConfirm()` (existing app-wide confirm
  pattern, matches convention rather than a bespoke type-to-confirm) → downloads matching punches
  as JSON (same shape as backup) → deletes them from `punches` in chunks of 500 once the download
  has fired. History is moved to a file, not destroyed — keeps the payroll-record-retention
  concern from the earlier wipe discussion satisfied.
  - **Safety floor:** cutoff can't be more recent than 6 months ago (`ARCHIVE_MIN_MONTHS_AGO`,
    both a JS validation check and the date input's `max` attribute) — prevents accidentally
    archiving punches still mid-submission/export. Arbitrary but conservative default; easy to
    adjust (one constant) if Julio wants a different threshold.
  - Known limitation, same as `runBackup()`: there's no browser callback confirming a download
    actually completed/saved before the delete proceeds — this mirrors an existing accepted
    limitation elsewhere in the app rather than introducing a new one.
- Employees/Jobsites/Departments/Activities wiping **dropped from scope** — they don't
  meaningfully contribute to database size, so a wipe tool for them doesn't serve this goal. (If
  a separate "clear test data before go-live" utility for those 4 is wanted later, that's a
  distinct, smaller ask — not pursued here.)
- `app_version` in the backup payload synced to v47.8 (same dual-tracked spot as the version
  badge, noted in the table further down this file).

**Still open / explicitly deferred:**
- **Part B (backup restore)** — not built this round; got sidelined by the wipe reframing. Still
  wanted per Julio, semantics already agreed: wipe-and-reinsert (exact match to backup file),
  scoped to just the current 5 tables.
- **Part D (audit log)** — untouched, own design pass needed (see v47.7 entry below for the open
  questions: no per-admin identity exists today, scope of loggable actions, retention policy).

**Verified:** `node --check` on `app.js` + a 12-assertion logic harness covering the report-range
fallback (both-empty, from-empty-with-to-set, from-set-with-to-empty, both-set) and the archive
cutoff floor (exact boundary, one day inside it, well past it, today).

---

## ✅ v47.7 — Database Maintenance modal shell (Part A of a 4-part feature)

**Context:** Julio wants a proper "Database Maintenance" area covering backup, backup restore,
selective database wipe, and a separate audit log feature. Scoped into 4 independently-buildable
pieces (see "On the horizon" below for B/C/D — none of that is built yet):
- **A (this entry):** move the backup button into Settings, wrap it in a new modal shell.
- **B:** backup restore.
- **C:** selective database wipe (by table).
- **D:** audit log (separate design pass — see open questions below).

**What shipped (Part A only):**
- Backup card removed from the Overview tab.
- New "Database Maintenance" entry point card added to the bottom of the Settings tab →
  `openDbMaintModal()` / `closeDbMaintModal()` (`#dbmaint-modal-bg`).
- `runBackup()` moved into the new modal **unchanged** — same `#backup-btn` / `#backup-status`
  ids, same logic, just relocated. Backup description copy corrected to accurately describe what
  it covers today.
- `app_version` recorded inside the backup payload updated to match this release (was stale at
  v47.4 — this is the second of the two version-bump spots noted in the table below).

**Findings from investigating current backup (relevant to Parts B/C):**
- Backup covers 5 tables only: `employees`, `jobsites`, `departments`, `activities`, `punches`
  (capped to the last 90 days). It does **not** include `pt_settings`, `pt_timecard_status`, or
  the legacy `submissions` table (still live — used by the PDF export's duplicate-check, not
  fully retired despite the v44.0 rewrite).
- Table names are inconsistent with the "`pt_` prefix" convention — only `pt_settings` and
  `pt_timecard_status` actually carry it; `employees`/`jobsites`/`departments`/`activities`/
  `punches`/`submissions` predate that convention and were never renamed.

**Open questions before B/C/D can be built:**
- **B (restore):** wipe-and-reinsert per table (Claude's lean) vs. merge/upsert? Scope restore to
  only the tables present in the backup file being loaded?
- **C (wipe):** exact table list, plus how to handle dependents — e.g. wiping `employees` orphans
  `punches` and `pt_timecard_status` rows unless those are wiped together. Needs a hard
  confirmation step given how destructive this is.
- **D (audit log):** biggest open item — **no per-admin identity exists today** (Master/GM panel
  is a single shared password, not individual logins), so admin-level actions could only be
  attributed generically as "Admin" unless individual admin accounts are added first (a feature of
  its own). Also needs: which actions get logged (punch edits are obvious; employee/activity/
  jobsite/settings changes and force-submit/override/send-back are open), and a retention policy
  (manual "Clear" only vs. auto-purge by age).

---

## ✅ v47.6 — Admin correction modal: per-punch flags

**Problem:** `openAdminEmpCorrect()` / `refreshAdminEmpCorrect()` (the modal that opens when an
admin clicks an employee's name in the Submissions panel) listed every punch for the period but
gave no visual indication of which ones were actually flagged — same three categories the
Submissions panel already rolls up into that employee's row-level "⚠️ ..." summary one screen up
(unresolved auto-clock, pending lunch waive, punch after submission), just not surfaced per punch
here. Admin had to open each punch to check.

**Fix (`refreshAdminEmpCorrect()`):**
- Now also fetches the employee's `pt_timecard_status` rows for the period via
  `getEmployeeStatusRows()` (needed to evaluate `isOutOfSubmission` per punch, which requires each
  punch's own jobsite's status row).
- Per punch: `autoFlag = autoClocked && !editedAfterAuto`, `waiveFlag = isPendingWaive(e)`,
  `oosFlag = isOutOfSubmission(e,row)` — same helpers used elsewhere, no new logic invented.
- Flagged punches: hours text turns red + bold; a small red "⚠️ …" label appears under the
  jobsite/time line naming which reason(s) apply (e.g. "Unresolved auto-clock · Pending lunch
  waive"), so the admin knows *why* without opening it.
- Confirmed (no code change needed): the modal's "Edit" button already opens the shared
  `openEditModal()`, which unconditionally shows the lunch-waive approve/deny block whenever a
  punch has a pending request — so waive resolution already works from this modal, and the list
  already auto-refreshes after save.
- Also confirmed: hours shown in this modal were already `paidHours(e)` — the same fully-adjusted
  (scheduled-end credit + rounding + lunch deduction) figure used everywhere else hours are
  totaled, not raw elapsed time.

**Verified:** `node --check` on `app.js` + a 16-assertion logic harness covering all three flag
types individually, resolved states no longer flagging (edited auto-clock, decided waive), missing
status row, still-open stage, and a multi-flag punch combining all three reasons.

---

## ✅ v47.5 — Overview "Ready to Export" tile spans current + last period

**Problem:** the tile (added v47.3) only counted the **current** pay period. On the morning right
after a period rolls over — exactly when Brad processes payroll — the tile read **0**, because the
new current period had barely started while the just-closed last period (which actually had ready
timecards) wasn't counted at all.

**Fix:**
- `computeReadyCountForPeriod(period)` (new helper, `app.js` — sits next to `isFullyReadyForExport`)
  factors out the status/punch query + `isFullyReadyForExport` filter so it can be run against any
  period, not just current.
- `refreshMasterOverview()` now calls it for **both** `getPeriodByOffset(0)` (current) and
  `getPeriodByOffset(1)` (last) in parallel and displays the **sum** in `#m-stat-ready`.
- `_overviewReadyPrefPeriod` (new global) is set each refresh: `'last'` if current is 0 and last
  has ready employees, otherwise `'current'`.
- Tile click-through changed from `switchMasterTab('submissions')` directly to a new
  `goToReadyExports()`, which sets `_subPeriodMode='last'` when `_overviewReadyPrefPeriod==='last'`
  before calling `switchMasterTab('submissions')` — so clicking the tile lands on whichever period
  actually has the ready employees, instead of always opening on Current and showing an empty list.
- `index.html`: tile's `onclick` updated to `goToReadyExports()`; version badge → v47.5.

**Verified:** `node --check` on `app.js` + a 16-assertion logic harness covering
`isFullyReadyForExport` regression, the period-preference decision, and the click-through routing
(including the case where an admin had manually left the Submissions panel on "Last" — confirmed
the new logic doesn't force it back to "Current").

---

## ✅ v44.0 — 3-Tier Submission Flow (Employee → Supervisor → Admin) — COMPLETE

**The flow:** Employee reviews their own punches and **submits** their timecard → Supervisor reviews per-employee and does a single **site-wide submit** (only covers already-submitted employees; stragglers stay open) → Admin/GM sees per-jobsite submission status and does the **final export** from the Submissions panel. Supervisors no longer need to export/email PDFs — the GM does it from the office. Supervisor PDF export is demoted to a preview tool.

**Data model — `pt_timecard_status`, schema changed mid-arc (Build 3):** moved from **one row per employee per pay period** to **one row per employee per pay period PER JOBSITE**. Reason: employees can split a period across multiple jobsites (and multiple supervisors), and each site needs its own independent submit/export lifecycle — a single shared row was found to conflate two different supervisors' actions for the same employee. `stage` column (`open → emp_submitted → sup_submitted → exported`), additive timestamps. **No row for a jobsite = 'open' at that jobsite.** `employee_id` is `bigint` (matches `employees.id`). Migration (`migration_v44_build3.sql`, run by Julio) is non-destructive — the new unique constraint is strictly looser than the old one, so no data conflicts, no backfill.
```sql
CREATE TABLE pt_timecard_status (
  id               bigint generated always as identity primary key,
  employee_id      bigint not null,
  period_start     date not null,
  period_end       date not null,
  stage            text not null default 'open',
  emp_submitted_at timestamptz,
  sup_submitted_at timestamptz,
  exported_at      timestamptz,
  jobsite          text,
  updated_at       timestamptz not null default now(),
  unique (employee_id, period_start, jobsite)  -- was (employee_id, period_start) before Build 3
);
```

**Locked design decisions (all confirmed with Julio):**
- **Employee submit:** button lives at the **top of the My Timecard modal**; always available. Caution warning if submitting **before** period end; clean submit **after**. **Auto-clocked punches block** submission → kicked back to the modal to fix via Edit. One submit action writes **one status row per distinct jobsite** the employee worked that period. Employee can **pull back** — but **only while no site has advanced past `emp_submitted`** (aggregate `maxStage` across all their site-rows). Post-submit punches don't require re-submit → supervisor gets an out-of-submission flag (matched per-site).
- **Editing while submitted:** at `emp_submitted` (no site advanced yet), Add/Edit are disabled — the employee must **pull back first**. Hard-locked once **any** site reaches `sup_submitted` (partial per-site self-edit was ruled out of scope — simpler to lock the whole card).
- **Supervisor:** reviews per-employee (flag/fix), submits **site-wide** in one action, scoped to the supervisor's own assigned jobsites; submits only already-submitted employees at those sites, stragglers stay open. **Color-coded per-employee stage chip** in the time log (Option A — one extra `pt_timecard_status` query per log refresh, scoped to the supervisor's sites). PDF export demoted to a **preview/preliminary** tool.
- **NEW — Supervisor "Force Submit":** for an employee who can't/didn't submit themselves (away, forgot, fired, on vacation, etc.), the supervisor reviews/corrects their punches and force-submits on their behalf for whichever of the supervisor's own sites they haven't submitted (`open → emp_submitted`). Gated by the same clean-punches check as everywhere else (blocks on unresolved auto-clocks / pending lunch waives). **No audit marker** — a forced submission is indistinguishable from a normal one; only the resulting stage is tracked.
- **Admin Submissions panel (fully rewritten):** period selector (**Current / Last**, mirrors the supervisor's pattern — added specifically because the "submit whatever period is being viewed" issue from Build 2 applies here too). **Jobsite accordions**; an employee appears under **every** jobsite they logged hours at that period (not just one "home" site — the data model has no fixed employee→jobsite assignment). Header shows **"X of Y submitted"** (site-level `sup_submitted` count). Employee row: name · ✓ once that site is `sup_submitted` · a separate **"Exported" badge** once fully exported (deliberately NOT the same coloured-chip pattern as the supervisor log) · total period hours (all sites) · **failsafe flags** (never submitted · stuck at emp_submitted · out-of-submission punches · unresolved auto-clocks · pending waives) with an **Override** button when the flag is override-eligible (blocked instead if punches need fixing first).
- **NEW — Admin override:** for when **neither** the employee nor the supervisor can act, the admin does both jobs at once — one button pushes a flagged employee's *that-site* row straight to `sup_submitted`. Same clean-punches gate. No audit marker.
- **Export mechanics (the trickiest piece — see rationale below):** readiness is tracked **per site**, but the actual export **fires per employee, all-or-nothing**, only once **every** jobsite that employee worked has reached `sup_submitted`. When it fires, it generates **one full consolidated PDF/Excel file per employee** (all hours, all sites — matching the existing template, which already splits a multi-site employee into column-groups within one sheet) and stamps `exported` on **every one of that employee's site-rows simultaneously**. Stragglers (not yet ready at every site) stay pending and get swept up on a later export click. Per-site export buttons + one all-sites button at the top; both use this same all-or-nothing-per-employee logic, just with a different eligibility filter. Format picker (PDF / Excel Pack) unchanged.
  - *Why not literally per-site partial exports:* first considered, but the payroll Excel template expects one complete file per employee per period — splitting an employee's hours across separate per-site files would mean Brad Rogers could work from partial numbers if he only opened one of the files. Reconsidered mid-build and changed to the all-or-nothing-per-employee approach above.
- **`submissions` table stays** — still used only by the supervisor preview-export's duplicate detection. `pt_timecard_status` is fully separate and is what the admin panel reads.
- Old first-submission-wins submissions-list UI (and its `deleteSubmission()` function) **removed entirely**, replaced by the panel above.

**Known minor limitation (not fixed, low priority):** `openSubmissionsExport()` reuses the Report tab's Excel Pack filename logic, which reads whatever `m-filter-site` / `m-filter-emp` currently hold on the Report tab — so the downloaded zip's filename may not reflect the Submissions-panel scope (data inside the file is still correct either way; this is cosmetic only).

**Bank Hours** (employee requests to bank/draw hours over 88/period) remains **shelved to a future feature** — not part of this v44.0 arc.

---

## 🗂 File Structure

| File | Purpose |
|---|---|
| `index.html` | All UI markup, modals, screens |
| `app.js` | All logic, Supabase calls, state |
| `styles.css` | All styling |
| `payroll-template.js` | **(v40.0)** Embedded base64 blank payroll Excel template, loaded by the Excel-pack export. Auto-generated — do not hand-edit. |
| `HANDOFF.md` | This file — living handoff + project history (formerly `CURRENT_STATE.md`) |
| `CLAUDE.md` | Repo guide for Claude Code — workflow, handoff protocol, orientation |
| `PanoramaTrack_Future_Features.md` | Roadmap / future ideas |

---

## 🗄 Database (Supabase)

**Tables:** `employees`, `jobsites`, `departments`, `activities`, `punches`, `submissions`, `pt_settings`

`pt_settings` (added v36.1, extended v36.2) is a single config row (`id = 1`) holding app-wide pay rules: `rounding_enabled`, `rounding_minutes`, `sched_end_enabled`, `sched_end_time`, `sched_end_window`, `lunch_enabled`, `lunch_minutes`, `lunch_threshold_hours`. Loaded on boot into `APP_SETTINGS`; edited in the master admin Settings tab. Rules are display/export-only — punch rows are never modified.

`punches` columns of note: `employee_id`, `employee_name`, `department`, `jobsite`, `clock_in`, `clock_out`, `activities` (array), `auto_clocked`, `edited_after_auto`, `manual_entry` (bool, added v37.0 — true for punches created/edited via the supervisor/master manual Add-punch flow OR (v41.0) via employee self-edit in My Timecard; surfaces an amber "✎ Manual" badge in the logs either way — no separate flag distinguishes who made the edit), `lunch_waive_requested` + `lunch_waived` (v42.0 — per-shift lunch waive, see below).

**Lunch waive columns (v42.0, SQL run by Julio):**
- `lunch_waive_requested` (bool, `NOT NULL DEFAULT false`) — the employee's "I worked through lunch" tick at clock-out. Always true/false.
- `lunch_waived` (bool, **nullable, no default**) — the supervisor's decision. Three states by design: `NULL` = pending (no decision yet), `true` = approved (skip the lunch deduction for this punch), `false` = denied (keep the deduction). Code must check `=== true` / `IS NULL` explicitly, never truthiness (null and false are both falsy in JS).
- A punch is a **pending waive** when `lunch_waive_requested = true AND lunch_waived IS NULL` — that's the condition surfaced by the needs-review filter, the Needs Review tile, and the supervisor export gate. Helper: `isPendingWaive(entry)` in app.js.

Supervisors are employees with `dept = 'Supervisor'`. Supervisor password stored in `supervisor_password` column. Supervisor jobsite assignments stored in `supervisor_jobsites` (text array).
No separate supervisors table.

---

## ⚠️ Standing Build Rules / Gotchas (read before every build)

- **Dark-mode text color — NEVER rely on the browser default.** The app defaults to dark mode (`body` background is near-black `#000`), but no global rule colors bare text/headings. Any element whose color isn't set by a class or inline style falls back to browser-default **black → invisible in dark mode.** This has bitten us twice now (v40.1 review-gate names, v41.0 My Timecard heading). **Rule going forward: every new text element — headings, `<strong>`, custom spans, dynamically-injected HTML — must get an explicit theme-aware color (`color:var(--txt)` / `--txt2` / `--txt3`), never a hard-coded hex and never nothing.** A global `h1,h2,h3,h4{color:var(--txt)}` fallback was added in v41.0 to catch bare headings, but injected markup and non-heading elements still need explicit colors. Use the `--txt*` vars (they flip per theme automatically); avoid literal `#000`/`#111`/`black`.
- **`position:fixed` bars** rely on `#app` having no `transform`/`filter`/`contain` (which would trap fixed descendants) — keep it that way.
- **Native scrollbars are invisible on mobile/PWA** — use the custom JS scroll-rail pattern (see v39.1), not CSS scrollbar styling.
- **Stale-render races** in async refreshers — guard with a sequence number (e.g. `_supLogSeq`, `_masterLogSeq`).
- **Row-template variables must survive edits.** The log row builders (`refreshMasterLog`/`refreshSupLog`) declare locals (`color`, `si`, `idx`, `hrs`…) just above the `return` template literal. When inserting badges or columns near there, don't delete those `const` lines — a missing one throws `ReferenceError` *inside* the `.map()` and silently blanks the whole table (bit us in v42.0 → fixed v42.2). After editing a row builder, smoke-test that the log still renders rows.

---

## ✅ Features Currently Working

- Employee PIN clock-in / clock-out with jobsite + activity selection
- Auto-clock out at 12 hours (flagged with orange border in logs)
- Supervisor panel: view/edit punches, preliminary & final PDF export
- Master admin panel: manage employees, jobsites, activities, departments
- Pay period logic: bi-weekly, anchored date, with offset support
- Duplicate submission detection (blocks re-submitting a final)
- Archived jobsites panel
- Submissions tracking panel (master admin)
- Dark/light/auto theme toggle (kiosk + persists app-wide)
- PWA manifest + installable on iOS/Android
- PDF export with activity codes (e.g. `41-001 (Interior Steel)`)
- Preliminary export allowed for in-progress periods
- Multi-period view in supervisor log (Today / Yesterday / Current / Last / 2 periods ago)
- Master admin Report tab: same period buttons as supervisor (Today / Yesterday / Current / Last / 2 periods ago), defaults to current pay period on open
- In-app "Backup Now" button (master admin) — downloads JSON of all tables
- Corfix safety reminder — pops up at clock-in if jobsite has a Corfix URL configured
- Jobsite extra fields — address, GC, job number, Corfix URL (editable in master admin)
- **Session persistence across app close/reopen** — supervisors and master admin stay logged in for up to 8 hours (refreshes on activity); stored in `localStorage` so it survives tab close and returning to the app
- **Supervisor permission gating** — a supervisor cannot change another supervisor's kiosk PIN or login password (admin only); they can still change their own and manage regular employees' PINs. UI-level guard (Reset PIN button hidden + PIN field locked + password field hidden when editing another supervisor), with a matching guard in `saveEmployee` against DOM tampering
- **Clickable Live tiles (supervisor panel)** — the three Live stat tiles now jump to the Time log with the right view: Head Count → Today + "still clocked in only"; Yesterday's Head Count → Yesterday; Needs Review → "needs review only" showing ALL outstanding flagged records (period-independent, matches the tile count). Backed by a new filter dropdown on the supervisor Time log (`s-filter-flags`: All records / Still clocked in only / Needs review only)
- **Review gate on supervisor submit** — a supervisor cannot submit a report (preliminary OR final) while any punch in the selected range is still auto-clocked. A blocking modal lists the affected employees + clock-in times; "Review these now" jumps the Time log into the needs-review filter to fix them. The gate clears automatically as each auto-clock is edited to a real clock-out. Master admin export is intentionally NOT gated (admin override) — instead it gets a non-blocking warning (see v40.1 below).
- **Configurable pay rules (master admin Settings tab, v36.1 + v36.2)** — three admin-toggleable rules, all Supabase-backed (shared across devices) and display/export-only (raw punches untouched):
  - **Punch-time rounding** — rounds each clock-in/out to nearest 15 / 6 / 5 min (neutral nearest-mark / 7-8 rule). Default 15 min, off by default.
  - **Paid break-in-lieu credit** — clock-outs within a window (default 15 min) before a scheduled end (default 3:30 PM) are paid to the scheduled end; later punch-outs are never clipped. Off by default.
  - **Unpaid lunch deduction (v36.2)** — subtracts an unpaid lunch (default 30 min) from any shift longer than a threshold (default 5h, deduction applies to shifts *over* the threshold). Off by default. Applied as the final step after credit-then-round. With it enabled, a 7:00–3:30 day now reads **8.0h** (8.5h elapsed − 0.5h lunch). Auto-clocked and estimated punches are left exact, same as the other two rules.
  - Order: credit → round → lunch. Auto-clocked and estimated punches are always left exact. On-screen review tables show RAW times with PAID hours; PDF/CSV exports show ADJUSTED times + paid hours.
- **Manual punch entry (v37.0)** — "+ Add punch" button in both the supervisor and master logs, for an employee who forgot to clock in/out entirely. Reuses the edit modal in an add mode (`openAddPunchModal(ctx)`): employee dropdown (full active roster, alphabetical), clock-in (required), clock-out (optional — covers in-only cases), jobsite, activities. Inserts a new `punches` row with `manual_entry = true`, shown with an amber "✎ Manual" badge in both logs. Both supervisors and master can use it; supervisor scope is the full roster (per Julio's call). NOT included this version (noted for future): overlap guard against double-booking an employee, and a manual marker in CSV/PDF exports.
- **Master admin export — review warning instead of checklist (v40.1)** — the old shared 4-checkbox checklist is gone from the admin export path. `openMasterExportConfirm()` now checks the current filtered log for auto-clocked/unreviewed punches: none found → straight to the PDF/Excel Pack format picker (`#master-format-modal`); some found → a non-blocking warning modal (`#master-review-modal`) showing a count (expandable to the full name + clock-in list), with "Review now" (jumps to the master log's needs-review filter via the existing `goToReport({flags:true})`) or "Export anyway" (secondary/outline-styled override button → proceeds to the format picker). Admin export remains intentionally ungated — this is a heads-up, not a block. Supervisor's checklist/review-gate modal is untouched.
- **Quick-set time buttons on Edit/Add Punch modals (v40.1)** — saves having to pick a date/time for the common case of fixing an auto-clock-out or backfilling a forgotten punch. Edit Punch modal: Clock-out gets two buttons, **3:15 PM** / **3:30 PM**, which stamp that time onto the *same date as the punch's existing clock-in* (correct for fixing an auto-clock from any day, not just today). Add Manual Punch modal: Clock-in gets **Today 7:00 AM** / **Yesterday 7:00 AM**; Clock-out gets **Today 3:15/3:30 PM** / **Yesterday 3:15/3:30 PM** (4 buttons). Implemented as `quickSetEditOut(hh,mm)` and `quickSetAddTime(fieldId,'today'|'yesterday',hh,mm)`; the three button rows (`#out-quickset-edit`, `#in-quickset-add`, `#out-quickset-add`) are toggled by `openEditModal()` / `openAddPunchModal()` since the modal is shared between both flows.
- **My Timecard — employee self-edit (v41.0)** — a new "My Timecard" option on the kiosk screen, beside Clock In / Out, so employees can fix their own forgotten/incorrect punches without going through the supervisor. Employee enters their PIN (same as clock-in) to open `submitTimecardPin()` → `openMyTimecard(emp)`, which lists their punches for the **current pay period only** (`getPeriodByOffset(0)`), pulled fresh from Supabase. They can edit any of the four fields on an existing punch (clock-in, clock-out, jobsite, activities) via `openMyTcEdit(dbId)`, or add a punch they forgot entirely (missing clock-in or clock-out) via `openMyTcAdd()` — a simplified single modal shared between both flows (`#mytc-edit-modal-bg`), not the full supervisor Add-Punch modal. Every self-edit applies **immediately** (no approval queue — the agreed "flagged-but-live" model) and is written with `manual_entry = true`, the same flag supervisors already use, so it surfaces with the existing amber "✎ Manual" badge in the supervisor/master logs — no new flag, no separate before/after audit trail; supervisors follow up with the employee directly if a flagged edit looks off. **Locked once submitted:** if the current period already has a `final` row in `submissions` for that employee, the screen goes view-only (`mytc-locked-note` shown, Add/Edit buttons hidden) — only a supervisor or master admin can touch it from that point. No min/max time-shift guardrail (per Julio's call) beyond staying inside the current period's date range.

---

## 🚧 What Was Last Being Worked On

**Last session date:** July 2, 2026
**Tasks completed this session:**
- **v44.0 Build 3 of 3 — Admin side + schema retrofit. Stamps the version badge/backup payload to v44.0 — the 3-tier submission flow is now complete.** DB migration required (`migration_v44_build3.sql`, provided this session — non-destructive, see the v44.0 section at the top of this doc for the SQL and rationale).
  - **Schema change: `pt_timecard_status` → one row per employee per period PER JOBSITE** (was per employee per period). Discovered mid-design: an employee splitting a period across two jobsites (two different supervisors) would have had their single shared status row conflated by whichever supervisor submitted first. `jobsite` is now part of the unique key and **required** on every write — `setTimecardStage()` now refuses (`{ok:false}`) if called without one.
  - **Data-layer retrofit (`app.js`):** `getTimecardStatus(empId, periodStart, jobsite)` now takes a jobsite and returns one site's row. New `getEmployeeStatusRows(empId, periodStart)` returns ALL of an employee's site-rows for a period. `getAllStatusForPeriod(periodStart)` now returns `{empId: [rows...]}` (array per employee, was a single row). New aggregate helpers `minStage(rows)` / `maxStage(rows)` (least/most-advanced stage across an employee's site-rows) and `isFullyReadyForExport(rows, sitesWorked)` — the last one takes the employee's **worked jobsites** (from punches) as well as their rows, specifically so a worked site with **no row at all** still correctly blocks readiness rather than being silently skipped (caught by the assertion harness this session — see Verified below).
  - **My Timecard retrofit:** `myTcStatus` (single row) → `myTcStatusRows` (array). `openMyTimecard()` loads via `getEmployeeStatusRows`; lock uses `maxStage` (hard-locked once **any** site reaches `sup_submitted`); editable only while zero rows exist. `submitMyTimecard()` now writes **one row per distinct jobsite** in that period's punches (`Promise.all`). `retractMyTimecard()` resets **every** existing site-row back to `open` (re-checks `maxStage` against a fresh fetch first, same "too late" guard as before). Employee-facing UI/copy unchanged — still one Submit button regardless of how many sites they worked.
  - **Supervisor retrofit (`refreshSupLog`, `submitSiteToOffice`):** the per-employee card now computes its stage chip from `minStage` over **only this supervisor's own jobsites** (an employee's rows at other supervisors' sites don't affect this card). `submitSiteToOffice()` / `doSubmitSiteToOffice()` now operate on `{empId, jobsite}` pairs instead of just employee IDs, so a supervisor covering multiple sites can submit independently per site.
  - **NEW — Supervisor "Force Submit" (`forceSubmitEmployee`).** Button appears on an employee's card when they have punches at one of the supervisor's sites but no status row there yet. Fetches fresh punches for that employee/site/period, gates on unresolved auto-clocks / pending waives (alert + block, same wording pattern as elsewhere), confirms, then writes `emp_submitted` for each open site on the employee's behalf. No audit marker — indistinguishable afterward from a normal employee submission.
  - **Admin Submissions panel — full rewrite (`refreshSubmissionsPanel` + new functions), replaces the old first-submission-wins list.** Reads `pt_timecard_status` instead of `submissions` (that table is now supervisor-preview-only, untouched by this panel).
    - **Period selector** (`setSubPeriod`/`subStatusPeriod`, Current/Last) — added specifically because the same period-rollover issue flagged in Build 2 applies here too.
    - **Jobsite accordions** (reuses the existing `emp-card`/`toggleEmpCard` pattern). An employee can appear under **every** jobsite they logged hours at that period — there's no fixed employee→jobsite assignment in this data model (jobsite lives on the punch, not the employee), and Julio confirmed multi-site employees should show at each site rather than being forced under one "primary" one.
    - Header: **"X of Y submitted"** per site (site-level `sup_submitted+` count).
    - Employee row: name → **✓** once that site is `sup_submitted`, plus a separate **"Exported" badge** once fully exported (deliberately a different visual treatment than the supervisor log's coloured chip, per Julio) → total period hours (**all sites**, via `paidHours`) → failsafe flags with inline **Override** button (or "Fix punches first" if blocked).
    - **Failsafe flags:** never submitted (only flagged once the period's ended — suppressed on an in-progress "Current" period to avoid noise) · stuck at `emp_submitted` · out-of-submission punches (per-site match, not a shared row) · unresolved auto-clocks · pending lunch waives.
    - **NEW — Admin override (`adminOverrideSite`).** For when neither the employee nor supervisor can act — pushes that employee's *this-site* row straight to `sup_submitted` (standing in for both steps). Same clean-punches gate as Force Submit. No audit marker.
    - **Export (`openSubmissionsExport`, per-site buttons + one all-sites button at top).** Eligibility = `isFullyReadyForExport` (every jobsite the employee worked is `sup_submitted`) — genuinely all-or-nothing per employee, not per site. Fetches that employee's full-period punches (all sites), points the existing `_masterLogs` + Report-tab date fields at this scoped set (see the new `_pendingExportStampFn` comment in `app.js` for why `_masterLogs` has to be set directly — `masterExportRange.logs` turned out to be dead code, since `_masterLogs` is initialized to `[]`, which is truthy, so the `_masterLogs || masterExportRange.logs` fallback could never actually reach the fallback), then opens the **same PDF/Excel format picker** the Report tab uses. On completion, `doMasterExcelZip()`/`generateMasterPDF()` call the pending stamp callback, which writes `stage='exported'` to **every** row for each included employee (all their sites at once) and refreshes the panel. Stragglers not yet ready anywhere stay pending for a later export click.
    - **Design pivot during this build:** per-site partial exports (only that site's hours) were the initial plan, but the Excel Pack template expects **one complete file per employee per period** — a multi-site employee split across separate per-site files risked Brad Rogers working from partial numbers. Changed to all-or-nothing-per-employee before writing any export code.
  - **Removed:** the old `refreshSubmissionsPanel` (read `submissions`, grouped by period, "first-submission-wins" framing) and `deleteSubmission()` — both fully replaced, no longer referenced anywhere.
  - **Files changed:** `app.js` (data layer, My Timecard, supervisor retrofit + Force Submit, full Submissions panel rewrite + admin override + export; version badge → v44.0), `index.html` (version badge → v44.0; `#mpanel-submissions` replaced — period buttons, all-sites export button, `#submissions-list` container; old period/supervisor filter selects removed). **No** `styles.css` / `payroll-template.js` change — new UI is inline-styled with existing theme vars (`--amber`/`--amber-l`/`--blue-l`/`--blue-d`/`--green`, all confirmed already defined). **Migration required** — see `migration_v44_build3.sql`.
  - **Known minor limitation (cosmetic only, not fixed):** the Excel Pack zip filename (built in `doMasterExcelZip` from `m-filter-site`/`m-filter-emp`) reads whatever the Report tab's own filter dropdowns currently hold, since both features share those DOM fields. The exported *data* is always correctly scoped to the Submissions-panel selection regardless — only the filename text could look off if the Report tab has filters set. Low priority; flagged for a future polish pass if it bothers Julio in practice.
  - **Post-delivery fix:** the constraint-lookup `DO` block in `migration_v44_build3.sql` originally failed with `operator does not exist: information_schema.sql_identifier[] = text[]` — `array_agg(kcu.column_name ...)` returns `sql_identifier[]`, which has no direct `=` against a `text[]` literal even though each element casts individually. Fixed by casting inside the aggregate: `array_agg(kcu.column_name::text ORDER BY kcu.column_name)`. Migration file re-delivered with the fix; the rest of the migration (and all of Build 3's app code) was unaffected.
  - **Verified:** `node --check` clean on `app.js`; HTML div-balance delta unchanged from baseline (pre-existing +1, not introduced by this build); a 19-assertion logic harness (extracted the pure stage/readiness functions in isolation) covered `minStage`/`maxStage` aggregation, `isOutOfSubmission` per-site matching, and — the one real bug this caught before it shipped — `isFullyReadyForExport` incorrectly treating a worked-but-never-submitted jobsite as "not blocking" when only checking existing rows; fixed by passing the employee's worked jobsites in alongside their rows.

**Last session date:** July 2, 2026
**Tasks completed this session:**
- **v44.0 Build 2 of 3 — Supervisor side.** Middle slice of the 3-tier flow. Version badge/backup-payload still **v43.0** (Build 3 stamps v44.0). No DB migration (uses the Build 1 `pt_timecard_status` table + helpers). No `styles.css` / `payroll-template.js` change — new chips/badges/blocks are inline-styled with theme vars.
  - **Per-employee stage colours in the supervisor time log (`refreshSupLog`) — Option A.** One `getAllStatusForPeriod(supStatusPeriod().start)` call per refresh, re-guarded by the existing `_supLogSeq` sequence number (a second race-check added after the extra async call). Each employee card now carries a **stage chip** next to the name + a **left-border accent**, via new `supStageChip(stage)`:
    - **grey "Not submitted"** (open / no row) → **amber "✓ Submitted — review"** (emp_submitted) → **green "✓ Sent to office"** (sup_submitted / exported). Deliberately grey→amber→green (distinct hues) rather than the near-identical blue/green in this palette.
  - **Out-of-submission surfacing (`isOutOfSubmission`, defined in Build 1, now wired).** Per-row "⚠️ After submit" badge on any punch whose clock-in is newer than the employee's `emp_submitted_at`, plus an "N ⚠️ after submit" count in the card summary line — flags employees who worked after handing in their card (no re-submit required from them).
  - **New helper `supStatusPeriod()`** — maps the log's period mode to the stage period: `last`→offset 1, `prev2`→offset 2, everything else (`today`/`yesterday`/`current`)→offset 0 (the in-progress period employees submit against). Used by both the colours and the site-submit action so they always agree.
  - **Site-wide "Submit site to office" action.** New primary block at the bottom of the Log tab (above the demoted preview export), with a period label (`#s-submit-period-label`, set in `setSupPeriod`) and a live "N ready to send · N already sent · N not submitted" summary (`#s-submit-summary`, updated by `updateSubmitSummary()` at the end of every `refreshSupLog`, counted over the shown employees).
    - `submitSiteToOffice()` runs an **authoritative period-scoped pass independent of the display filter**: queries punches at the supervisor's assigned jobsites within `supStatusPeriod()`, builds the roster, then moves every employee at `emp_submitted` → `sup_submitted`. `open` employees are left untouched (stragglers stay for a later pass); already-`sup_submitted` are skipped (idempotent). Confirm dialog states how many will be sent and how many stay open; empty-state alerts ("no submitted timecards yet"). `doSubmitSiteToOffice()` does the writes via `Promise.all` of `setTimecardStage(id, period, SUP, jobsite)` (jobsite preserved from the emp-submit stamp), reports any failures, then `refreshSupLog()` repaints (submitted employees flip to green). This is what **hard-locks** those employees' My Timecard (Build 1 keyed the lock off stage ≥ `sup_submitted`).
    - **Period-anchor decision flagged for Julio** — see the "⚠️ One decision made in Build 2" note in the v44.0 section above. Anchored to the viewed period (not hard-wired "current") to avoid missing a just-ended period after the offset rolls.
  - **Supervisor PDF export demoted to a preview tool.** Wording-only — **all machinery intact** (`openExportConfirm` / review-gate / est-clockout / dup-check / checklist / `generatePDF` / `doExport`, and the `submissions`-table writes that the future admin preview-export dup-detection relies on). Relabels: export section header → "Preliminary export (preview)" with a subtext saying the office finalizes; the export button demoted from `btn-primary` to a neutral outline `btn` and relabelled ("Preview PDF →" / "…(partial)" / "…(preliminary)" in `setSupPeriod`); confirm-modal title/subtext/submit-button → preview framing (`openChecklist` + `closeConfirmModal` + the static defaults in `index.html`); **chk4** reworded from "…sent to head office and cannot be recalled" → "…this PDF is a preview for my own use — the official payroll export is finalized by the office"; chk3 softened to "look accurate for my review"; prelim-banner button "Review & submit final →" → "Review timecards →".
  - **Files changed:** `app.js` (new `supStatusPeriod`/`supStageChip`/`updateSubmitSummary`/`submitSiteToOffice`/`doSubmitSiteToOffice`; `refreshSupLog` stage fetch + chips + out-of-submission badges + summary; `setSupPeriod` button relabels + submit period label; `openChecklist`/`closeConfirmModal` relabels), `index.html` (Submit-to-office block + demoted preview block in `#spanel-log`; export-confirm-modal defaults + chk3/chk4 wording; prelim-banner button). Version strings untouched (still v43.0).
  - **Verified:** `node --check` clean on `app.js`; HTML div balance preserved (delta unchanged from the pre-edit file). **Standing-rule checks:** all new injected text uses theme-aware colours (chips are explicit bg+colour pills); the `refreshSupLog` row-builder locals (`idx`, `ph`, `hrs`, and the new `statusRow`/`stage`/`chip`/`oos`) are all declared above their template literals — smoke-test that the supervisor log still renders rows after deploy.

- **v44.0 Build 1 of 3 — Data layer + Employee submission side (My Timecard).** First slice of the 3-tier submission flow (see the "v44.0 IN PROGRESS" section at the top of this doc for the full design). Version badge/backup-payload intentionally **left at v43.0** — Build 3 stamps v44.0.
  - **Data layer (`app.js`) — the single source of truth for the whole flow.** New `pt_timecard_status` helpers near the engine helpers (just after `isPendingWaive`):
    - `TC_STAGE` constant (`OPEN/EMP/SUP/EXPORTED` → the string values) + `TC_STAGE_RANK` (0–3, for at-or-past comparisons).
    - `getTimecardStatus(empId, periodStart)` → one employee's status row for a period (`maybeSingle`); `null` = open.
    - `getAllStatusForPeriod(periodStart)` → all rows for a period as a `{empId: row}` map (for Build 2 supervisor colors + Build 3 admin panel).
    - `setTimecardStage(empId, period, stage, jobsite)` → upsert on `(employee_id, period_start)`, stamps the matching `*_submitted_at` / `exported_at` timestamp. Returns `{ok, error}`.
    - `stageOf(row)` (null row → `'open'`), `stageAtLeast(stage, target)`.
    - `isOutOfSubmission(entry, statusRow)` → true if a punch's clock-in is newer than `emp_submitted_at` while stage ≥ `emp_submitted` (the "worked Saturday after submitting Friday" supervisor flag; detected at query time, no extra column). **Wired into UI in Build 2.**
    - `myTcRunningHours(punches)` → `{hours, pendingWaiveCount}`. Sums `paidHours` over **completed** punches only (skips still-in), and **optimistically treats a pending lunch waive as approved** (temporarily flips `lunchWaived` for the calc, then restores — never mutates the real record). Approved/denied waives already flow through `paidHours` normally.
  - **My Timecard — running-hours total (`#mytc-total`).** New `renderMyTcTotal()` shows "Hours accumulated this period" using `myTcRunningHours`, with a small disclaimer line: "Excludes N punches still clocked in." and/or "Includes N pending lunch waives — final hours may be lower if your supervisor denies…". Uses the rounding/deduction engine (via `paidHours`), excludes active punches, includes pending waives optimistically — exactly per Julio's spec.
  - **My Timecard — submit / pull-back bar (`#mytc-submit-bar`, at the very top).** New `renderMyTcSubmitBar()` renders one of three states off the stage:
    - **open** → green "Submit my timecard →" button.
    - **emp_submitted** → green "✓ Timecard submitted" panel with a **"Pull back"** button.
    - **sup_submitted+** → grey "✓ Submitted & locked" status, no actions.
    - `submitMyTimecard()` — **auto-clock gate** (blocks + alert pointing them to Edit the offending punch(es); does NOT proceed); then a **before-period-end caution** via `showCustomConfirm` ("Submit before the period ends?") vs. a **clean submit after**; writes `stage='emp_submitted'` (with the most-recent punch's jobsite for admin grouping), then reloads the modal. Guarded against double-tap (`myTcBusy`).
    - `retractMyTimecard()` — re-checks the DB stage first (in case the supervisor just submitted → "Too late to pull back"), else writes `stage='open'` and reloads.
  - **My Timecard — lock rework.** `openMyTimecard()` no longer checks `submissions` for a `final` row. It now loads the stage via `getTimecardStatus`:
    - `myTcLocked` = stage ≥ `sup_submitted` (hard view-only; `#mytc-locked-note` shown, Add hidden).
    - `myTcEditable` = stage is exactly `open` (new flag). At `emp_submitted`, Add/Edit are **disabled** — a hint line tells the employee to pull back first (makes "submitted" a real handoff). `openMyTcAdd()` / `openMyTcEdit()` / the per-row Edit button now gate on `myTcEditable` (was `myTcLocked`).
  - **State vars added:** `TC_STAGE` / `TC_STAGE_RANK` (consts), `myTcStatus`, `myTcBusy`, `myTcEditable`. All reset in `closeMyTimecard()`.
  - **What Build 1 does NOT do yet (comes in Builds 2–3):** supervisors/admins can't yet *act* on submissions — no status colors, no site-submit, no admin panel rework. An employee submitting today simply writes a `pt_timecard_status` row and gets the submitted/locked UX; nothing downstream breaks. `isOutOfSubmission` is defined but not yet surfaced (Build 2).
  - **Files changed:** `app.js` (all the above), `index.html` (`#mytc-submit-bar` + `#mytc-total` at the top of `#screen-mytc`). **No** `styles.css` / `payroll-template.js` change. **No new migration** (the `pt_timecard_status` table was already created by Julio before this build). Version strings untouched (still v43.0).
  - **Verified:** `node --check` clean; 17-assertion logic harness passed (stage ranking, out-of-submission detection, running-hours with active-punch exclusion + optimistic/approved/denied waive handling + no-mutation guard); HTML div balance preserved.

- **v43.0 — UI: employee lists → accordion (mobile fix) + activities alphabetical:** Batch of three UI changes agreed one at a time before build.
  - **Employee lists converted to accordion (Admin + Supervisor panels).** The old 5-column tables overflowed on mobile — the Deactivate/Reset-PIN action buttons in the last column were pushed off-screen with no horizontal scroll. Both panels now use the existing punch-log accordion pattern (`emp-card` / `emp-card-header` / `emp-card-body` + `toggleEmpCard()`). Collapsed header shows **Name + PIN**; expanded body shows Dept, assigned jobsites (supervisors only, Admin panel), and the action buttons. Removed the `<table>` markup for both; new containers `#s-emp-accordion` (supervisor) and `#m-emp-accordion` (admin). Rewrote `refreshSupEmps()` and `refreshMasterEmps()`.
  - **Deactivate → "Remove" with hide-on-remove (Option B).** Chose to keep the DB `active` flag (no true DELETE — protects historical punch rows that reference `employee_id`) but change the UX so removed employees don't clutter lists. **Supervisor panel:** shows active employees only. **Admin panel:** shows active employees first, then a "Removed employees" section with those cards greyed-out (`opacity:.55`) and an **Activate** button to bring them back — so Admin retains a re-activation path with no DB surgery. The button on active employees is renamed **Remove** (was "Deactivate"); `toggleEmpActive()` unchanged in logic (sets `active=false/true`), now also refreshes the supervisor accordion if present. No DB migration.
  - **Activities listed alphabetically (Option A — everywhere).** Was sorted by `sort_order`. Now sorted by `name` (`localeCompare`) in: the admin Activities panel (`refreshActivitiesPanel`), the clock-out activity picker (`renderActList`), the supervisor/master edit-punch grid (`openEditModal`'s `edit-act-grid`), and the My Timecard grid (`buildMyTcActGrid`). Because ordering is now alphabetical, the admin panel's **↑/↓ reorder buttons and the position-number column were removed**; `moveActivity()` is now dead code (function left in place, no callers) and the `sort_order` column is retained but ignored for display (`addActivity` still stamps one — harmless). No DB migration.
  - **Files changed:** `index.html` (both employee tables → accordion `<div>`s; version badge → v43.0). `app.js` (`refreshSupEmps`, `refreshMasterEmps`, `toggleEmpActive`, `refreshActivitiesPanel`, `renderActList`, `buildMyTcActGrid`, `openEditModal` grid; backup payload → v43.0).
  - **Note:** the earlier v42.3 dark-mode settings-label fix (below) is already folded into this same delivery.

- **v42.3 — Bugfix: settings panel checkbox labels invisible in dark mode:** The three `<label>` elements in the admin Settings panel (Punch-time rounding, Paid break-in-lieu, Unpaid lunch deduction) had `font-weight:600` but no `color`, so they fell back to browser-default black — invisible against the dark background. Fixed by adding `color:var(--txt)` to all three label elements. `index.html` only.

**Last session date:** June 30, 2026
**Tasks completed this session:**
- **v42.2 — Bugfix: admin reporting log rendered nothing (regression from v42.0):** The master reporting log showed no rows for any filter/date range. Cause: the v42.0 edit that added the 🍴 lunch-waive badges to `refreshMasterLog()` accidentally deleted the adjacent line `const si=JOBSITES.indexOf(l.jobsite);const color=si>=0?getSiteColor(si):'#555';`. The row template still referenced `${color}` for the jobsite stripe, so each row threw `ReferenceError: color is not defined` *inside* the `.map()` callback, which aborted the whole `tbody.innerHTML` assignment → empty table. Filters/dropdowns/date logic were never affected; only row rendering. Fix: restored the one deleted line right before the row `return`. `app.js` only.

**Last session date:** June 30, 2026
**Tasks completed this session:**
- **v42.1 — Lunch waive toggle moved to top of activities list:** Contained UI tweak. The "I worked through lunch" toggle card (`#lunch-waive-row`) now sits *above* `#act-list` instead of below it, so it's the first thing seen on the clock-out screen. `margin-top:14px` → `margin-bottom:14px` for correct spacing above the list. No JS change — the custom scroll-rail math (`updateActScroll`) reads total page scroll height regardless of element order, so it's unaffected. `index.html` only (+ this doc).

**Last session date:** June 30, 2026
**Tasks completed this session:**
- **v42.0 — Per-shift lunch waive (worked-through-lunch request + supervisor approval):** Closes the last piece of the lunch arc. Automatic lunch deduction (v36.2) docks 30 min from any shift over 5h; this lets an employee who genuinely skipped lunch and left early request that the deduction be waived — but as a *request the supervisor approves*, never an auto-apply, so there's no standing daily incentive for 50–100 people to claim free time.
  - **Design (all confirmed with Julio before build, one question at a time):**
    1. **Two flags, not one.** `lunch_waive_requested` = the employee's ask; `lunch_waived` = the supervisor's decision. Request ≠ approval.
    2. **`lunch_waived` is a nullable boolean** (null/true/false = pending/approved/denied) rather than a separate status column — same three states, one column, `paidHours` still checks a plain boolean. Chosen over an enum because the states won't multiply.
    3. **Capture = always-visible toggle on the clock-out (activity) screen**, no popup, no threshold gating the prompt. Employee ticks "I worked through lunch (no break taken)" → sets `lunch_waive_requested=true`. Threshold is handled downstream: an approved waive on a short shift simply has nothing to subtract.
    4. **Approval = per-punch approve/deny in the edit modal**, surfaced via the **export gate** (not a standalone review screen). The gate — previously triggered only by unresolved auto-clocks — now also blocks on pending waives, listing both kinds.
    5. **Bulk "Approve all for [Name]"** inline in the export-gate modal (common case: someone worked through lunch all period). **Denial stays individual** (more scrutiny) — done one-at-a-time via "Review these now" → edit modal.
    6. **Needs-review filter + Needs Review tile** now catch pending waives in addition to auto-clocks, so "Review these now" lands on a combined list and the tile count matches.
  - **DB migration (Julio ran before build):** `ALTER TABLE punches ADD COLUMN lunch_waive_requested boolean NOT NULL DEFAULT false;` and `ADD COLUMN lunch_waived boolean;` (nullable, no default). Existing rows: requested=false, waived=null — so none are caught by the gate. No backfill.
  - **Engine:** `paidHours()` skips the lunch deduction only when `entry.lunchWaived===true` (explicit `===`, not truthiness — null/false both keep the deduction). New `isPendingWaive(entry)` helper (`requested===true && waived==null`) is the single source of truth for the gate, filter, and tile. `dbRowToEntry()` maps both columns (`lunchWaiveRequested`, `lunchWaived`).
  - **Capture:** new `#lunch-waive-row` toggle card on `#screen-activity` (at the top of the activities list, above `#act-list`, visually set apart); `lunchWaiveRequested` global + `toggleLunchWaive()`; reset in `showActivityScreen()`; written in `confirmClockOut()` alongside the activities/clock-out update.
  - **Approval UI:** `#edit-waive-wrap` block in the shared edit modal, shown only when the punch carries a request (`setupEditWaive(entry)`); Approve/Deny buttons (`setEditWaive(bool)` → `_editWaiveDecision`, rendered by `_renderEditWaive()`); persisted in `saveEdit()` only when a decision was made this session (`_editWaiveDecision!==null`). Hidden in Add-Punch mode.
  - **Surfacing:** status chips (🍴 Waive pending / Waived / Waive denied) added to both supervisor and master log rows; supervisor per-employee summary gained a pending-waive count; supervisor needs-review query (`refreshSupLog` `review` branch) and Needs Review tile (`refreshSupLive`) extended with an `.or(...)` / second count for pending waives.
  - **Export gate:** `openExportConfirm()` now collects `pendingWaives` alongside `needsReview` and blocks if either is non-empty. `showReviewGate(autoList, waiveList)` rewritten with two labeled sections; waives grouped by employee with an "Approve all" button → `approveAllWaivesFor(empId)` (bulk `lunch_waived=true`, heals memory, then re-runs `openExportConfirm()` so the gate clears or advances). Master export path remains intentionally ungated (badges only).
  - **Files changed:** `index.html` (lunch-waive toggle on `#screen-activity`; `#edit-waive-wrap` approve/deny block in edit modal; restructured `#review-gate-bg` into auto + waive sections; version badge → v42.0). `app.js` (`dbRowToEntry`, `paidHours`, new `isPendingWaive`/`toggleLunchWaive`/`setupEditWaive`/`_renderEditWaive`/`setEditWaive`/`approveAllWaivesFor`; `showActivityScreen`, `confirmClockOut`, `openEditModal`, `openAddPunchModal`, `saveEdit`, `refreshSupLog`, `refreshSupLive`, `refreshMasterLog`, `openExportConfirm`, `showReviewGate`; `lunchWaiveRequested`/`_editWaiveDecision`/`_reviewGateWaives` state; backup payload → v42.0).
  - **Note / to verify in testing:** `approveAllWaivesFor()` re-runs `openExportConfirm()` after writing, which re-fetches fresh logs so the gate either clears or advances to the next step. Confirm that flow feels right in practice.
  - **Scope deliberately left out:** the lunch-waive toggle is on the main clock-out screen only — it is NOT surfaced in the v41.0 "My Timecard" employee self-edit path (would be scope creep; not discussed). If an employee edits a punch in My Timecard, the waive flags are left as they were.

**Last session date:** June 30, 2026
**Tasks completed this session:**
- **v41.0 — My Timecard: employee self-edit of their own punches:** Too many employees were forgetting to clock in or out entirely, and chasing every one down was overloading the supervisor. This adds a new self-service path so employees can correct their own punches directly, scoped tightly enough to keep the existing supervisor-policing model intact.
  - **Design (confirmed with Julio before build):** employees can edit only their own punches, and only within the **current pay period** — once that period has a final submission on record, only a supervisor/master admin can touch it from then on. Edits **apply immediately** (flagged-but-live, not a request/approval queue, matching Julio's call). All four punch fields are editable (clock-in, clock-out, jobsite, activities), including adding a punch the employee forgot entirely. No before/after value is retained — the supervisor follows up directly with the employee if a flagged edit looks off. No min/max time-shift guardrail beyond staying inside the current period.
  - **Access:** a new **"My Timecard"** button sits beside the existing "Clock In / Out" button on the kiosk screen. Employee enters their PIN (same PIN pad, same lookup as clock-in) → `submitTimecardPin()` → `openMyTimecard(emp)`.
  - **Screen (`#screen-mytc`):** lists the employee's own punches for the current pay period only, queried fresh from Supabase each time (not from the in-memory `timeLog`, which only caches open punches). Each punch shows date, jobsite, in/out times, activities, and the existing "In" / "✎ Manual" / "Auto-clocked" badges. A "+ Add a missed punch" button sits above the list.
  - **Editing:** reuses a dedicated, simplified modal (`#mytc-edit-modal-bg` — separate from the supervisor/master `#edit-modal-bg` to avoid entangling employee-permission logic with that modal's existing add/edit/admin branches) for both "edit an existing punch" (`openMyTcEdit(dbId)`) and "add a missed punch" (`openMyTcAdd()`). Saving validates clock-out > clock-in and that both timestamps fall inside the current pay period, then writes with **`manual_entry = true`** — intentionally reusing the existing flag rather than adding a new one, so self-edits surface with the same amber "✎ Manual" badge supervisors already watch for in the supervisor/master logs (per Julio's call — no separate audit flag).
  - **Submission lock:** on opening "My Timecard", queries `submissions` for a `status = 'final'` row for that employee overlapping the current period (same overlap check the export duplicate-detection already uses). If found, the screen goes view-only — `#mytc-locked-note` is shown and the Add/Edit buttons are hidden.
  - **Open-punch consistency:** if an employee uses this to add their own missing clock-out, the in-memory `timeLog` cache on that device is updated/closed too, consistent with how the existing supervisor `saveEdit()` keeps memory and DB in sync.
  - **Roadmap impact:** this took the v41.0 slot that had been earmarked for the per-shift lunch-waive feature — that feature is now pushed to **v42.0** (see updated roadmap section below).
  - **Files changed:** `index.html` ("My Timecard" button + `#screen-mytc` + `#mytc-edit-modal-bg` markup; version badge). `app.js` (new `submitTimecardPin()`, `openMyTimecard()`, `closeMyTimecard()`, `renderMyTcList()`, `openMyTcAdd()`, `openMyTcEdit()`, `buildMyTcActGrid()`, `toggleMyTcAct()`, `closeMyTcEditModal()`, `saveMyTcEdit()`; new state vars `myTcEmp`/`myTcPeriod`/`myTcPunches`/`myTcLocked`/`myTcEditingDbId`/`myTcAdding`/`myTcEditActs`; backup payload version). No DB migration needed — reuses the existing `manual_entry` column.
  - **Post-build fix 1 — blank screen on load:** the new `#mytc-edit-modal-bg` modal was accidentally nested *inside* the still-open existing `#edit-modal-bg` modal, leaving two `<div>`s unclosed and breaking the whole DOM render. Fixed by closing the Edit Punch modal before opening the My Timecard modal (siblings, not nested). `index.html` only.
  - **Post-build fix 2 — black/unreadable heading in dark mode:** the My Timecard screen `<h2>` (`#mytc-name`) had no color rule and fell back to browser-default black, invisible on the dark background (same class of bug as the v40.1 review-gate names). Fixed by (a) adding a global `h1,h2,h3,h4{color:var(--txt)}` fallback in `styles.css` so no bare heading can hit this again, and (b) setting `color:var(--txt)` inline on `#mytc-name`. Also logged as a **standing build rule** in the new "Standing Build Rules / Gotchas" section near the top of this doc — all future text elements must get an explicit theme-aware color, never browser default. `styles.css` + `index.html`.


**Last session date:** June 25, 2026
**Tasks completed this session:**
- **v40.1 — Admin export checklist removed + review warning, dark-mode fix, needs-review race fix, quick-set time buttons:** A bundle of contained UI/bugfix tweaks, no structural changes.
  - **Master admin export — checklist replaced with a conditional warning.** The shared 4-checkbox checklist (`chk1`–`chk4`) that the master export path borrowed from the supervisor submit flow is gone. `openMasterExportConfirm()` now checks `_masterLogs` for any `autoClocked` records: if none, it jumps straight to the format picker (no extra modal at all — fewer clicks than before); if some exist, a new dedicated warning modal (`#master-review-modal`) shows a count (expandable via "Show details" to the full name + clock-in list, same data shape as the supervisor review-gate), with **Review now** (`masterReviewGoNow()` → reuses the existing `goToReport({flags:true})` to jump the master log into the needs-review filter) and **Export anyway** (styled as a secondary/outline button — a deliberate override, not the default next-step) → proceeds to a new dedicated format-picker modal (`#master-format-modal`, just the PDF/Excel Pack buttons, no checkboxes). Admin export stays intentionally ungated per existing design — this is a heads-up, not a block. Built as fully separate modals/functions from the supervisor's `#export-confirm-modal` so the supervisor checklist + blocking review-gate are completely untouched.
  - **Dark mode fix — review-gate employee names were invisible.** In `showReviewGate()`, the employee `<strong>` name had no explicit text color; nothing further up the DOM chain sets `color` either (`body{}` only sets background), so it fell back to the browser default (black) — invisible against the dark theme's near-black background. Fixed by adding `color:var(--txt)` directly on the `<strong>`. Same pattern was used for the new master review-warning list to avoid the same bug there.
  - **"Review these now" — fixed a stale-render race.** `goToSupReport('review')` calls `switchSupTab('log')`, which (via `initLogDates()`) resets the filter dropdown to default and kicks off its own `refreshSupLog()` call *before* the caller sets the filter to `'review'` and fires a second one — two competing async calls updating the same DOM, whichever resolves last wins. Fixed with a sequence-number guard (`_supLogSeq`): each call captures its own sequence number and only renders if it's still the latest one when its data arrives; any older, now-superseded call's results are silently dropped instead of overwriting the correct list. Also removed a redundant duplicate `refreshSupLog()`/`updateExportPreview()` call that `switchSupTab('log')` was firing on top of the one already triggered inside `initLogDates()` — that redundancy existed on every normal "Log" tab click too, not just this path. Applied the same `_masterLogSeq` guard to `refreshMasterLog()` for consistency, since the new "Review now" button on the master side reuses the identical `switchMasterTab('log')` → override filter → refresh pattern.
  - **Quick-set time buttons — Edit Punch & Add Manual Punch modals.** Saves picking a date/time by hand for the common case of fixing an auto-clock-out or backfilling a forgotten punch (these two modals share the same `#edit-in`/`#edit-out` fields). Edit Punch: Clock-out gets **3:15 PM** / **3:30 PM** buttons (`quickSetEditOut(hh,mm)`), which stamp that time onto the *same date as the punch's current clock-in value* — correct for fixing an auto-clock from any day, not just today. Add Manual Punch: Clock-in gets **Today 7:00 AM** / **Yesterday 7:00 AM**; Clock-out gets **Today 3:15 PM** / **Today 3:30 PM** / **Yesterday 3:15 PM** / **Yesterday 3:30 PM** (`quickSetAddTime(fieldId,'today'|'yesterday',hh,mm)`). The relevant button rows are toggled by `openEditModal()` (shows the 2-button edit row, hides both add-mode rows) vs. `openAddPunchModal()` (shows both add-mode rows, hides the edit row), since the modal is shared between the two flows. Existing `newOut<=newIn` / `aOut<=aIn` validation at save time already catches an inverted shift if mismatched buttons are clicked, so no extra guard was needed.
  - **Files changed:** `index.html` (removed `#master-format-picker` from `#export-confirm-modal`; added `#master-review-modal` + `#master-format-modal`; added quick-set button rows to the edit/add-punch modal; version badge). `app.js` (rewrote `openMasterExportConfirm()` + new `showMasterReviewWarning()`/`toggleMasterReviewList()`/`closeMasterReviewModal()`/`masterReviewGoNow()`/`masterReviewExportAnyway()`/`showMasterFormatModal()`/`closeMasterFormatModal()`; removed checkbox checks from `doMasterExcelZip()`; redirected its and `generateMasterPDF()`'s closing call to `closeMasterFormatModal()`; removed stale `master-format-picker` reference from `closeConfirmModal()`; `showReviewGate()` color fix; `_supLogSeq`/`_masterLogSeq` guards in `refreshSupLog()`/`refreshMasterLog()`; removed redundant call in `switchSupTab()`; new `quickSetAddTime()`/`quickSetEditOut()`; toggling added to `openEditModal()`/`openAddPunchModal()`; backup payload version).


- **v40.0 — Excel Pack export (one .xlsx per worker, zipped) — replaces the master CSV export:** A second master-admin export format that produces the GM's payroll timesheet, pre-filled, instead of the old flat CSV. The GM's downstream process is one Excel sheet per worker per pay period, so this generates one `.xlsx` per worker (matching the uploaded `Payroll_output_Sheet` template exactly — borders, legend, accounting block, `Brad Rogers`, and all pre-built K-column/Total formulas preserved) and bundles them into a single `.zip` for download. Built with **ExcelJS** (jsPDF can't write formatted Excel; SheetJS-free can't write styling) + **JSZip**, fully client-side. Approach: the blank template is embedded as base64 (`payroll-template.js`); for each worker the app reloads a fresh copy, drops values into mapped cells, and writes it back — so the GM's formatting/formulas survive untouched.
  - **Design (all confirmed with Julio before build):** scope = whatever the master log is filtered to (site/employee/date); one sheet per employee per pay period; up to 3 jobsites per week-block, up to 6 across the two weeks (week 2 can differ); each day = 2 rows for up to 2 activities with **hours split ½/½** when 2 codes (full hours on row 1 when 1 code); Job# header = the jobsite's manually-entered abbreviated name+code (`jobsites.job_number`), fallback to the site name; OT ignored; accounting summary left blank (head office).
  - **Filenames:** zip = `[Filter] - [PayPeriodEnd].zip` where Filter is the active jobsite and/or employee filter (`Site - Employee`, or just one, or `All Records` when unfiltered); each inner file = `Employee Name - [PayPeriodEnd].xlsx`. Period end = the master log "to" date; H3 (pay-period date) = the "from" date.
  - **Cell map (per sheet):** B3 name · H3 period start · B5/E5/H5 (wk1) & B24/E24/H24 (wk2) job headers · day grid rows 8–21 (wk1) / 27–40 (wk2), Sun→Sat, 2 rows each · Code/Hrs columns C/D (job1), F/G (job2), I/J (job3). Stray Julio leftovers in the "blank" template (`D43=71.5`, `G43=0` — values, not formulas) are reset at write time to `=D22+D41` / `=G22+G41` so the ST total is correct on every sheet.
  - **Overflow:** an employee with 4+ jobsites in a week gets a second file (` (2)` suffix), jobs chunked 3-per-sheet — no data dropped. Export-time notif reports how many workers hit this.
  - **Edge cases handled:** 3+ activity codes at the *same* jobsite on the *same* day (the parked GM question) → first code on row 1, the rest slash-joined on row 2, hours ½/½; logged to console. Still-clocked-in punches are skipped (no hours yet). Punches outside the 14-day grid are skipped + logged.
  - **⚠️ Known caveats flagged to Julio (not yet resolved):** (1) **Employee code (B2) is blank** — the `employees` table has no code field (`JG001`-style); B2 is wired but left empty until a code field is added or head office fills it. (2) **OT cells** — the template's OT total formulas sum the *second* row of each day; since ½-split now puts hours on row 2, the OT cells will read non-zero on any 2-activity day. Left untouched per "ignore OT"; can be neutralized to 0 on request. (3) The template was **converted .xls→.xlsx** (required — ExcelJS can't read legacy .xls); eyeball the first real export against the GM's original. (4) H3 holds the period *start date* and overwrites the "Pay Period" placeholder text, per Julio's instruction.
  - **Files changed:** `index.html` (ExcelJS+JSZip+template `<script>` tags, CSV button → Excel-pack button, version badge), `app.js` (removed `doMasterExport` CSV fn; added `doMasterExcelZip()` + helpers `_xlB64ToU8`/`_xlSanitize`/`_xlNumericCode`/`_xlRound2`; backup payload version), **new** `payroll-template.js` (embedded base64 blank template).

- **v39.1 — Custom scroll rail + tappable arrows on the activity screen:** The v39.0 full-screen checklist removed the dropdown, but Julio still wasn't getting a "this can scroll" feeling from the plain page scroll — confirmed the root cause: this screen relies on native page/PWA scrolling (no inner fixed-height box, `#app` just grows with content), and native scrollbars are essentially invisible on mobile/installed-PWA regardless of CSS styling, which is why the earlier v38.4 themed-scrollbar attempt never showed up for him either. Rather than fight native scrollbar APIs again, this builds a fully custom, self-drawn scroll-position indicator plus large tappable arrows — both driven by real `window.scrollY`/`scrollHeight`/`innerHeight` math, so they render identically everywhere instead of depending on what the OS/browser chooses to show. Per Julio's choices: arrows are tappable (auto-scroll on press, not just visual hints), and this is scoped to the clock-out activity screen only, not applied app-wide.
  - **Added:** `#act-scroll-overlay` — a `position:fixed` overlay (constrained to `#app`'s `max-width:520px` column, same centering trick as `.act-confirm-bar`) holding: `.act-scroll-rail` (a thin track + `#act-scroll-thumb`, resized/repositioned via JS to reflect actual scroll fraction — not a native scrollbar), and two 48px circular buttons (`#act-arrow-top` ▲ / `#act-arrow-bottom` ▼) that fade in only when there's content to scroll to in that direction.
  - **New JS:** `updateActScroll()` — reads `window.scrollY`, `document.documentElement.scrollHeight`, and `window.innerHeight`, sizes/positions the thumb proportionally within the rail, and toggles the `.show` class on each arrow. Guarded on `#screen-activity` actually being the active screen (cheap check up front, so it's a no-op everywhere else) and attached to `window`'s `scroll`/`resize` events. `scrollActivityBy(dir)` — what the arrows call — scrolls the page by ~60% of viewport height (`window.scrollBy({behavior:'smooth'})`), repeatable per tap.
  - **Also fixed in passing:** `showActivityScreen()` now resets `window.scrollTo(0,0)` on entry. This app's screens all share one underlying page scroll (`.screen{display:none}` just toggles which screen occupies it), so without this the activity screen could open already scrolled from whatever position a previous screen left behind — needed for the new rail/arrows to read correct state on entry, not a general app-wide scroll-reset (out of scope per "this screen only").
  - Files changed: `index.html` (new scroll-overlay markup + version badge), `styles.css` (new `.act-scroll-*` rules), `app.js` (`updateActScroll()` + `scrollActivityBy()` + scroll-reset in `showActivityScreen()` + backup payload version).


**Last session date:** June 17, 2026 (earlier in the same day)
**Tasks completed this session:**
- **v39.0 — Activity selection redesigned as a full-screen checklist (replaces the v36–v38 dropdown):** The collapsed dropdown approach (v36 original, v38.4 scrollbar+fade, v38.5 chevrons) never solved the core discoverability problem — a tiny arrow or thin scrollbar just isn't a strong enough signal on a phone someone's tapping through quickly mid-shift. Since the clock-out activity screen is already dedicated solely to this one task, the dropdown was removed entirely and replaced with the full activity checklist shown directly as the screen's main content — every activity visible in an ordinary scrolling list, no popup, no scroll-hint mechanics needed (a normal full-page scroll is something everyone already understands). Per Julio's call: the "selected activities" tag-pill summary was dropped (checkmarks in the list itself already show what's picked), and the Confirm/Cancel buttons are now pinned to the bottom of the screen in a fixed bar so they're always reachable without scrolling back down through a long activity list.
  - **Removed:** the entire v36–v38.5 dropdown mechanism — `act-dropdown-wrap/btn/list-wrap/list`, the scroll fade (`act-fade-top/bottom`), the chevrons (`act-chevron-top/bottom`), the tag pills (`act-tags`/`act-tag`), and their JS (`renderActDropdown`, `renderActTags`, `removeActTag`, `updateActDropdownLabel`, `toggleDropAct`, `toggleActDropdown`, `updateActFades`, the outside-click-to-close listener, the scroll listener).
  - **Added:** `#act-list` — a plain checklist container rendered directly in the page flow (`renderActList()`), using `.act-list-item` rows (renamed from `.act-dropdown-item`, slightly larger touch targets — 18px checkboxes, 13px row padding — since it's now the primary screen content rather than a cramped popup). Tapping a row toggles it via the new `toggleAct(name,id)` (renamed from `toggleDropAct`, simplified since there's no dropdown-open state to preserve).
  - **Added:** `.act-confirm-bar` / `.act-confirm-bar-inner` — a `position:fixed` bar pinned to the bottom of the viewport (constrained to the app's `max-width:520px` column so it doesn't span the full window on desktop test views), holding the Confirm/Cancel buttons with safe-area padding for iOS home-indicator clearance. It's nested inside `#screen-activity`, so it automatically hides along with the rest of the screen when another screen is shown (no extra JS toggle needed) — relies on the fact `#app` has no `transform`/`filter`/`contain` that would otherwise trap `position:fixed` descendants. `#screen-activity` got matching `padding-bottom:140px` so the scrollable checklist content doesn't end up hidden behind the fixed bar.
  - **Roadmap impact:** this took the v39.0 slot that had been earmarked for the per-shift lunch-waive feature — that feature is now planned for **v40.0** (see updated section below).
  - Files changed: `index.html` (activity screen markup + version badge), `styles.css` (replaced dropdown/tag rules with checklist/confirm-bar rules, including light/auto theme overrides), `app.js` (rewrote the activity-screen functions + backup payload version).


**Last session date:** June 17, 2026 (earlier in the same day)
**Tasks completed this session:**
- **v38.5 — Chevron hints added to activity dropdown scroll affordance:** Follow-up to v38.4. The scrollbar styling alone wasn't a reliable visual cue on mobile (iOS Safari ignores `::-webkit-scrollbar` styling entirely, and native scrollbars typically only render while actively touched/dragged), so a small chevron (▴ / ▾) was added at the top/bottom edge of the dropdown as a clearer, more legible "more below" signal. Driven by the same scroll-position logic as the fade, not a separate check — when there's nothing to scroll to in a direction, neither the fade nor the chevron shows.
  - **Structure:** two new sibling divs inside `#act-dropdown-list-wrap` — `#act-chevron-top` (▴) and `#act-chevron-bottom` (▾) — sitting alongside the existing fade divs.
  - **JS:** `updateActFades()` extended to toggle `.show` on the two chevrons using the same `showTop`/`showBottom` booleans already computed for the fades; no new event listeners needed.
  - Files changed: `index.html` (two new chevron divs + version badge), `styles.css` (new `.act-dropdown-chevron*` rules), `app.js` (`updateActFades()` extended + backup payload version).
- **v38.4 — Activity dropdown scroll affordance:** The clock-out activity list (`#act-dropdown-list`) only shows a handful of items before needing a scroll, but had no visible scrollbar or hint that more activities existed below — easy to miss on a phone. Added a themed, always-visible thin scrollbar (cross-browser: `scrollbar-width`/`scrollbar-color` for Firefox, `::-webkit-scrollbar*` for Chrome/Safari) plus a top/bottom fade overlay that only appears when there's actually more to scroll in that direction (computed from `scrollHeight`/`scrollTop`/`clientHeight`, not just shown statically). Purely a UX/visual fix — no change to activity data, selection logic, or how punches are saved.
  - **Structure change:** the dropdown list is now wrapped in a new `#act-dropdown-list-wrap` div, which holds the border/background/shadow/rounding and clips its contents (`overflow:hidden`); the inner `#act-dropdown-list` is just the scrolling area; two new sibling divs (`#act-fade-top` / `#act-fade-bottom`) sit on top as the fade overlays, toggled via a `.show` class.
  - **New function:** `updateActFades()` — checks if the list is actually scrollable and how far scrolled, toggles the two fade overlays accordingly. Called on render (`renderActDropdown()`), on open (`toggleActDropdown()`), and on every scroll event (listener attached once to `#act-dropdown-list`).
  - **Renamed references:** all existing show/hide logic that used to target `#act-dropdown-list` directly (`showActivityScreen()`, `toggleDropAct()`, `toggleActDropdown()`, the outside-click listener, `confirmClockOut()`) now targets `#act-dropdown-list-wrap` instead — the inner list element keeps its old ID and is otherwise untouched.
  - Files changed: `index.html` (dropdown markup + version badge), `styles.css` (new wrap/scrollbar/fade rules), `app.js` (new `updateActFades()` + wrapper-ID updates + backup payload version).
  - Note: `styles.css` was not re-uploaded in that session — edited from the project copy, later confirmed identical to Julio's actual current file when re-uploaded.


**Tasks completed this session:**
- **v38.3 — Master admin PDF export + export bug fix:** Added PDF export to the master admin report, and fixed the async bug that was causing the export to always show "No records". After confirming all 4 checkboxes and tapping "Continue →", a format picker appears in-modal with "Export PDF" and "Export CSV" buttons. PDF matches the supervisor format — one time card per page, grouped by jobsite then alphabetically by employee; same columns, colours, auto-clock footnotes and signature line. Header band reads "MASTER ADMIN EXPORT". New functions: `masterConfirmStep2()`, `generateMasterPDF()`. Updated: `openMasterExportConfirm()` (uses `_masterLogs` cache, drives step-2 flow), `closeConfirmModal()` (resets picker on close). `index.html`: added `#master-format-picker` div inside confirm modal.


**Tasks completed this session:**
- **v38.1 (this session — hotfix to v38.0 nav reorg):** The v38.0 edit had broken `index.html` structurally — master admin panel loaded blank and the supervisor screen was showing the master panel.
  - **Root cause (index.html only — `app.js`/`styles.css` were fine):** the v38.0 nav edit overwrote the supervisor dashboard *body* with the master dashboard body and deleted the `<div id="screen-master">` wrapper. Net effect: (1) the supervisor nav (`stab-live/log/employees`) and all three supervisor panels (`spanel-live`, `spanel-log`, `spanel-employees`) were gone; (2) the `</div>` closing `screen-sup` was gone; (3) `screen-master` + its "Master Administrator" header no longer existed. So `screen-sup` literally contained the master nav/panels (→ supervisor login showed the master panel), and `showScreen('screen-master')` threw on a null element (→ master never loaded).
  - **Fix:** restored the supervisor nav + `spanel-live`/`spanel-log`/`spanel-employees` verbatim (unchanged since v37.1), re-closed `screen-sup`, and re-opened a proper `screen-master` wrapper with its header around the (kept-as-is) v38.0 grouped nav and all `mpanel-*`. No JS change needed — the v38.0 `switchMasterTab` is fully null-guarded and all supervisor functions were intact; only the backup-payload version string was bumped.
  - Verified: all 6 `screen-*` containers present and open at the same DOM depth (screen-master is a sibling of screen-sup, not nested); grouped nav (`mtab-overview/manage/reporting/settings`) + both sub-rows (`#msub-manage`/`#msub-reporting`) intact; no duplicate ids; `app.js` syntax clean (node --check).
  - Files changed: `index.html` (structure + version badge), `app.js` (backup payload version only). `styles.css` unchanged.
  - Version → v38.1.
- **v38.0 (this session — admin nav reorg):** Grouped the master admin tab bar from 8 flat tabs into 4 top-level tabs to stop the horizontal scroll/cramping (admins use it on both phone and desktop). New structure: **Overview · Manage · Reporting · Settings**.
  - **Manage** group → Jobsites · Employees · Departments · Activities (opens on **Employees**). **Reporting** group → Submissions · Report (opens on **Report**). Overview and Settings stay single (no sub-row).
  - Tapping a group tab reveals a contextual sub-nav row beneath the main nav (only the active group's row shows); the parent tab shows active whenever any child is active. Pure navigation reorg — all 8 underlying panels (`mpanel-*`) are untouched.
  - **`index.html`:** replaced the flat `.nav-bar` (8 `mtab-*` buttons) with 4 top buttons (`mtab-overview/manage/reporting/settings`) + two `.subnav-bar` rows (`#msub-manage`, `#msub-reporting`) of `.subnav-btn.msub-btn` children carrying a `data-tab`. Version badge → v38.0.
  - **`app.js`:** new `MASTER_TAB_GROUP` / `MASTER_GROUP_DEFAULT` maps + `switchMasterGroup(group)` (jumps to the group's default child). `switchMasterTab` rewritten to also set the parent-group active state, show/hide the correct sub-row, and highlight the active `.msub-btn` — existing panel-show + refresh calls unchanged, so all prior callers (`switchMasterTab('log')` / `('overview')`, Overview stat-card → `('employees')`) still work. Backup payload version → v38.0.
  - **`styles.css`:** new `.subnav-bar` (banded contextual strip) + `.subnav-btn`; active state uses `var(--blue-l)` / `var(--blue-d)` — a matched light-bg/dark-text pair in BOTH themes, so no per-theme override needed (avoids the amber-style contrast inversion).
  - Verified: app.js syntax clean (node --check); no other code referenced the old per-tab `mtab-*` ids.
  - Significant change (3-file nav restructure) → whole-number bump, agreed with Julio. This claims **v38.0**, so the per-shift lunch waive arc moves to **v39.0**.
- **v37.1 (this session — critical bug fix):** Auto-clock was overwriting real clock-outs.
  - **Symptom:** since ~Jun 8–9, employees clocked out normally (saw the green confirmation, write succeeded) but the punch later showed `auto_clocked = true` with an out-time of exactly clock-in + 12h. Jun 9 hit 6/10 auto-clocked. Confirmed real (Julio saw his own punch-out succeed, then revert).
  - **Root cause:** the app is now on personal phones (NOT shared kiosks — every employee runs the PWA). Each device loads ALL open punches company-wide at boot and runs `checkAutoServer` every 30s over that in-memory list, which is never refreshed after boot. The auto-clock UPDATE had no `clock_out is null` guard, so any device still running past an employee's 12h mark would overwrite that employee's already-recorded clock-out with a 12h auto-clock. With ~50–100 phones each holding everyone's open punches, the overwrite surface was huge. NOT caused by v37.0's code (auto-clock logic was untouched) — a latent flaw whose trigger rate spiked around Jun 8–9.
  - **Fix (`app.js`, `checkAutoServer`):** the auto-clock UPDATE is now guarded with `.is('clock_out', null).select()` — it only writes if the punch is still open in the DB, so a stale device can NEVER overwrite a real clock-out. When the guarded write affects 0 rows (already closed elsewhere), it heals the stale in-memory entry from the DB (or drops it if the row was deleted). In-memory state is only marked auto-clocked when the write actually succeeds.
  - **Server-side guard (SQL, run by Julio — essential here):** because personal phones can't be force-refreshed, old cached app versions would keep overwriting until each phone updates. A `before update` trigger on `punches` blocks any update that sets `auto_clocked = true` when `clock_out` is already non-null (returns OLD), preserving the real clock-out regardless of client version. Supervisor edits set `auto_clocked = false`, so corrections are unaffected.
  - **Data cleanup:** free Supabase tier = no backups, so ~11 clock-outs overwritten Jun 8–10 are unrecoverable from backup and are being fixed manually (edit each to the real end time; supervisors distinguish true forgot-to-clock-out from overwritten ones).
  - Verified (node harness): genuinely-open punch still auto-clocks; already-clocked-out punch is preserved (not overwritten); already-auto-clocked is a no-op.
  - Version → v37.1 (`index.html` badge, `app.js` backup payload).
- **v37.0 (prior session):** Manual punch entry — create a complete punch for someone who forgot to clock in/out.
  - **DB:** new column on `punches` (SQL run by Julio): `manual_entry boolean default false`.
  - **`index.html`:** edit modal made dual-mode — added title id (`edit-modal-title`), an add-only employee `<select>` (`add-emp-select` in `add-emp-wrap`, hidden in edit mode), ids on the save button (`edit-save-btn`) and delete row (`edit-delete-wrap`). New "+ Add punch" button in both the supervisor log card and master log filters card.
  - **`app.js`:** `addingPunch` / `addPunchCtx` globals; `openAddPunchModal(ctx)` drives the shared modal in add mode (full active roster sorted by name, blank times, hides delete row, relabels save "Add punch"); `saveEdit` gained an insert branch for add mode (validates employee + clock-in + out-after-in, inserts with `manual_entry:true`, refreshes whichever log opened it); `openEditModal` now resets the modal back to edit-mode UI (shared modal); `closeEditModal` clears the add flag; `dbRowToEntry` maps `manualEntry`; both log renders prepend an amber "✎ Manual" badge when `manualEntry` is true.
  - **Design decisions (with Julio):** button in BOTH logs; supervisor employee picker is the full roster (not scoped to assigned sites); audit badge included; overlap guard skipped (future); manual marker in exports skipped (future); treated as a significant change → whole-number bump.
  - **Badge color:** fixed `#f0a830` bg / `#3a2600` text (not the `--amber` var, which inverts between light/dark themes and would lose contrast). Kept the change to `app.js` + `index.html` only — `styles.css` untouched to avoid overwriting a possibly-stale project copy.
  - Verified: app.js syntax clean; add-flow validation node-tested (blocks no-employee / no-clock-in / out-before-in; valid with both times and in-only both produce `manual_entry:true`).
  - Version → v37.0 (`index.html` badge, `app.js` backup payload).
- **v36.2 (prior session — part 3 of v36):** Automatic unpaid lunch deduction.
  - **DB:** three new columns on `pt_settings` (SQL run by Julio): `lunch_enabled` (bool, default false), `lunch_minutes` (int, default 30), `lunch_threshold_hours` (numeric, default 5).
  - **Engine** (`app.js`): lunch deduction added as the final step in `paidHours` — after credit + round, if lunch is enabled and the punch isn't auto-clocked/estimated and the adjusted elapsed hours are *greater than* the threshold, subtract `lunchMinutes/60` (floored at 0). `APP_SETTINGS` gained `lunchEnabled / lunchMinutes / lunchThresholdHours` defaults; `applySettingsRow` maps the three new columns.
  - **No per-site edits needed:** because every hours total already routes through `paidHours`, the deduction flows automatically to supervisor log, master report, export preview, CSV, and PDF. Displayed in/out times are unchanged (option-B display choice) — only the Hrs number changes.
  - **UI:** new "Unpaid lunch deduction" block in the master admin Settings tab (`set-lunch-enabled` toggle, `set-lunch-minutes`, `set-lunch-threshold` inputs); `refreshSettingsPanel` populates them, `saveSettings` reads + upserts them.
  - Verified math (node harness): 7:00–3:30 (8.5h) → 8.0h; exactly 5h → no deduction (over-threshold, not at); 5.5h → 5.0h; 4h short shift untouched; auto-clocked 12h and estimated 9h left exact; disabled → no change.
  - Threshold uses *over* (`>`) not *at-or-over* — a shift of exactly 5h is not docked. Decided with Julio.
  - Version → v36.2 (`index.html` badge, `app.js` backup payload).
- **v36.1 (prior session — part 2 of v36):** Configurable pay rules — admin-controlled rounding + paid break-in-lieu credit.
  - **DB:** new `pt_settings` table (single row id=1) — namespaced to avoid collision with an unrelated `settings` table already in the project (JEG's Designs). SQL run by Julio. Holds `rounding_enabled / rounding_minutes / sched_end_enabled / sched_end_time / sched_end_window`.
  - **Engine** (`app.js`, near the time helpers): `applySettingsRow`, `roundTime` (local-clock nearest-interval, timezone-safe), `applySchedEnd` (credit up to scheduled end, no clipping), `adjustedTimes` (credit-then-round; skips auto-clocked + estimated), `paidHours`. `APP_SETTINGS` global with safe defaults; loaded in `bootApp` (defaults persist if row/table missing).
  - **Wired `paidHours` / `adjustedTimes` into every hours site:** supervisor log total + per-punch (raw times kept on screen), master report preview + table (raw times on screen), supervisor export preview total, master CSV export (adjusted times + paid hrs), PDF `consolidate` + rows + total (adjusted times + paid hrs). Auto-clock detection, live "elapsed" timer, and estimate-modal preview deliberately stay on RAW time.
  - **UI:** new master admin **Settings** tab (`mtab-settings` / `mpanel-settings`) with both rule toggles + inputs; `refreshSettingsPanel` populates from `APP_SETTINGS`, `saveSettings` upserts the row and updates the device immediately. `switchMasterTab` extended with `'settings'`.
  - Verified math (node harness): 7:00→3:15 credits to 3:30 (8.5h elapsed); 3:45 not clipped; 2:00 early-leave gets no credit; 7/8 rounding boundaries correct; auto-clocked punches unaffected by rules.
  - **Display choice (option B):** on-screen review tables show real punch times with paid hours in the Hrs column; edit modal still edits the true punch. PDF/CSV show adjusted times so the deliverable reconciles.
  - **Known gap by design:** no lunch deduction yet → a normal 7:00–3:30 day reads 8.5h. The 30-min unpaid lunch that brings it to 8.0h is v36.2.
  - Version → v36.1 (`index.html` badge, `app.js` backup payload).
- **v36.0 (prior session — part 1 of v36):** Review gate on supervisor report submission.
  - A supervisor can no longer submit a report (preliminary OR final) while any punch in the selected date range + jobsites is still auto-clocked (`auto_clocked = true`). The gate runs at the very start of the export flow, before the duplicate-check and estimated-clock-out steps.
  - On a blocked attempt, a new modal (`#review-gate-bg`) lists the affected employees and their clock-in times. "Review these now" closes the export and calls `goToSupReport('review')`, dropping the Time log into the needs-review filter so they can fix each one. "Cancel" backs out.
  - Because punches are re-fetched on every export attempt and editing an auto-clock flips `auto_clocked → false`, the gate clears itself as each one is resolved — no new data model.
  - **Master admin export is intentionally not gated** — admin can submit regardless (override).
  - `index.html`: added `#review-gate-bg` modal (after the dup modal); version badge → v36.0.
  - `app.js`: gate block added in `openExportConfirm` after the punch fetch; new `showReviewGate()` / `closeReviewGate()` / `reviewGateGoNow()`; backup payload version → v36.0.
  - **Shipped in v36.1 (part 2):** configurable rounding + paid break-in-lieu credit (see v36.1 entry above).
- **v35.7:** Two contained feature additions ahead of the Monday reporting period.
  - **Supervisor permissions:** supervisors can no longer change *other* supervisors' kiosk PIN or login password — admin only. They can still change their own and manage regular employees.
    - `index.html`: added `id="emp-sup-pass-field"` to the password field wrapper; added `#emp-restrict-note` lock message under the PIN field.
    - `app.js`: `refreshSupEmps` hides Reset PIN for other supervisors; `openEmpModal` locks the PIN field + hides the password field + shows the note when a supervisor edits another supervisor (`ctx==='sup'`); `saveEmployee` preserves the existing PIN/password in that case (DOM-tamper guard).
    - Note: this is a UI-level guard. Supabase anon key still allows direct DB writes — server-side enforcement waits on the RLS work (see short-list).
  - **Clickable Live tiles:** the three supervisor Live tiles are now tappable and jump to the Time log with the matching view.
    - `index.html`: added `onclick="goToSupReport(...)"` + pointer cursor to the three tiles; added the `s-filter-flags` dropdown to the Time log period selector.
    - `app.js`: new `goToSupReport(which)`; `refreshSupLog` now reads `s-filter-flags` — `review` runs a period-independent query for all outstanding auto-clocked+uncorrected punches (matches the tile count), `stillin` filters the date-bounded results to open punches; `setSupPeriod` clears the filter when a period button is clicked. Export preview is untouched (it queries independently by date).
  - Version bumped in `app.js` (backup payload) and `index.html` (version badge).
- **v35.6:** Session persistence improved for personal phone use.
  - Switched `pt_session` from `sessionStorage` → `localStorage` so session survives tab close, app backgrounding, and returning from the kiosk screen.
  - Extended session expiry from 10 minutes → **8 hours** (`SESSION_PERSIST_MS`).
  - Session timestamp now **refreshes on every user interaction** (inside `resetSupTimer` and `resetMasterTimer`) so an active user never hits the wall mid-shift.
  - Explicit logout (back to kiosk button or inactivity timeout) still clears `localStorage` as before.
  - Changes in `app.js`: `tryRestoreSession`, `resetSupTimer`, `resetMasterTimer`, `masterLogin`, `supLogin`.
  - Version bumped in `app.js` (backup payload) and `index.html` (version badge).

- **v35.5:** Master admin Employees tab — removed the Status column. Inactive employees now show "(inactive)" in grey next to their name. The Deactivate/Activate toggle button is now colour-coded: red when active (Deactivate), green when inactive (Activate). Changes in `app.js` (`refreshMasterEmps`) and `index.html` (table header).
- **v35.4:** PanoramaTrack logo is now clickable in the supervisor dashboard header and master admin dashboard header — clicking it navigates back to the kiosk screen.
- Fixed version display: was incorrectly showing `v36` — corrected to `v35.1` in both `index.html` and `app.js`
- Confirmed no material ordering system remnants remain in the codebase
- Version increment rules established and documented above
- **v35.2:** Master admin Report tab now defaults to current pay period on open. Replaced quick-select buttons with supervisor-style period buttons (Today / Yesterday / Current period / Last period / 2 periods ago).
- **v35.3:** Fixed Report tab filter reset behaviour in master admin panel.

**Status:** App fully working.

---

## 🐛 Known Bugs / Open Issues

- [x] **RESOLVED v37.1** — Auto-clock overwriting real clock-outs (see v37.1 task log). Fixed client-side (guarded update) + server-side (trigger). After deploy, employees' PWAs update on their own schedule; the DB trigger protects data in the meantime.
- [ ] **OPEN — Supabase RLS disabled (security).** Supabase flagged `punches` (and likely other tables) as publicly readable/writable because Row-Level Security is off — anyone with the project URL could read/edit/delete data. NOT the cause of the auto-clock bug (ruled out). Do NOT click "Resolve issue" / enable RLS without policies first — with the anon key and no policies it will take the whole app offline. Needs a deliberate pass: enable RLS + add policies (or move writes behind a server function) and rotate keys. Parked until the dust settles on v37.1.
- [ ] Manual cleanup of ~11 clock-outs overwritten Jun 8–10 (no backups on free tier — reconstruct from supervisor/employee knowledge via the edit modal).

---

## 💡 Next Features Planned

_(Full roadmap is in `PanoramaTrack_Future_Features.md`)_

**Priority short-list:**
- [ ] Tighten Supabase RLS policies (anon key currently allows full DB read/write)
- [ ] Kiosk lock screen — return to PIN entry after inactivity
- [ ] Hash employee PINs (currently plaintext in DB)

---

## ⏭ Next Session Agenda

**v44.0 is fully delivered (all 3 builds + the mid-arc schema retrofit).** No build is currently in-flight. Suggested next items, none committed yet:

- **Real-world shakeout of the multi-site paths.** Force Submit, admin override, and the all-or-nothing-per-employee export are new and haven't run against live multi-site data yet — worth watching the first couple of pay periods for any employee who genuinely splits sites.
- **Bank Hours** (shelved from v44.0 scope, see backlog below).
- Standing security items (RLS, kiosk lock screen, PIN hashing) — see the Priority short-list above.
- The Excel Pack filename cosmetic limitation noted in the v44.0 section above, if it turns out to bother Julio in practice.

---

### Post-v44.0 backlog (not committed)
**Per-shift lunch waive — ✅ SHIPPED in v42.0.** The lunch arc is complete: auto-deduction (v36.2) + per-shift waive request/approval (v42.0).

Candidate items:
- **Bank Hours** (shelved from v44.0 scope) — employees over 88 hrs/period request to bank hours in lieu of OT, or draw banked hours to top up a short period; passed to master admin (not supervisor), shown on exported PDFs + an Excel-export notice, with an admin-editable balance under the employee detail panel. Design partially discussed, deliberately deferred.
- **Per-shift lunch waive follow-ups:** surface the waive toggle in the My Timecard self-edit path; a "deny all" bulk action; a visible "waived" annotation on exported timesheets (the paid-hours *effect* already flows through exports).
- **Per-shift lunch waive — possible follow-ups if they come up in use:** surface the waive toggle in the My Timecard self-edit path too (deliberately left out of v42.0); a "deny all" bulk action (deliberately left individual); a waive marker in PDF/CSV/Excel exports (currently the badge is on-screen only — the *effect* on paid hours already flows through exports via `paidHours`, but there's no visible "waived" annotation on the exported timesheet).
- **NFC tag scanning** — explored as a PIN alternative; Web NFC works on Android Chrome, not iOS Safari. Parked, no decision.
- **Codebase file-splitting** — plain `<script>`-tag splitting (no bundler); export functions the natural first candidate. Discussed, not actioned.

See the Security / Priority short-list below for the standing open items (RLS, kiosk lock screen, PIN hashing).

---

## 🔑 Key Code Locations (in app.js)

| Feature | Function / search term |
|---|---|
| Clock-in flow | `clockIn()` |
| Clock-out flow | `clockOut()` |
| Auto-clock logic | `checkAutoServer()` / `AUTO_H=12`; runs every 30s (`setInterval` ~line 163). v37.1: write guarded with `.is('clock_out',null)` so it can't overwrite a real clock-out; also a DB `before update` trigger on `punches` blocks auto_clock writes onto already-closed punches |
| PDF generation | `generatePDF()` |
| Pay period calc | `getPayPeriod()` / `getPeriodByOffset()` |
| Submission tracking | `refreshSubmissionsPanel()` |
| Supervisor login | `activeSup` variable |
| DB init / boot | `bootApp()` |
| Export confirm flow | `openExportConfirm()` |
| Activity code lookup | `actCodeMap` / `formatTaskCode()` |
| Activity full-screen checklist (v39.0, replaces v36–v38 dropdown) | `showActivityScreen()` / `renderActList()` / `toggleAct(name,id)`; `#act-list` (checklist container), `.act-list-item` rows, `#activity-error`; fixed bottom bar `.act-confirm-bar`/`.act-confirm-bar-inner` holding Confirm/Cancel — all in `#screen-activity` in index.html; `.act-list*`/`.act-confirm-bar*` in styles.css |
| Activity screen custom scroll rail + tappable arrows (v39.1) | `updateActScroll()` / `scrollActivityBy(dir)`; `#act-scroll-overlay` (`.act-scroll-rail`/`#act-scroll-thumb`, `#act-arrow-top`/`#act-arrow-bottom`) in index.html; `.act-scroll-*` in styles.css |
| Supabase client | Top of `app.js` — `SUPABASE_URL` / `SUPABASE_KEY` |
| Theme toggle | `applyTheme()` / `setTheme()` / `pt-theme` (localStorage) |
| Backup | `runBackup()` |
| Corfix reminder | `showCorfixReminder()` / `JOBSITE_DATA` |
| Master report period select | `setMasterPeriod(mode)` / `_masterPeriodMode` |
| Supervisor period select | `setSupPeriod(mode)` / `_supPeriodMode` |
| Session persistence | `tryRestoreSession()` / `SESSION_PERSIST_MS` / `pt_session` (localStorage) |
| Supervisor permission gating | `refreshSupEmps()` / `openEmpModal(id,ctx)` / `saveEmployee()` — `restricted` flag; `#emp-sup-pass-field`, `#emp-restrict-note` in index.html |
| Live tile navigation | `goToSupReport(which)` → `setSupPeriod` + `s-filter-flags` + `refreshSupLog` |
| Submit review gate | `openExportConfirm()` (gate block) → `showReviewGate(autoList,waiveList)` / `closeReviewGate()` / `reviewGateGoNow()`; `#review-gate-bg` (two sections: `#review-gate-auto-section`/`#review-gate-list` + `#review-gate-waive-section`/`#review-gate-waive-list`) in index.html. v42.0: gate now also blocks on pending lunch waives, with bulk `approveAllWaivesFor(empId)`. Master path is intentionally not blocking — see "Master export review warning (v40.1)" row below |
| Lunch waive — capture (v42.0) | `#lunch-waive-row`/`#lunch-waive-chk` toggle at top of `#screen-activity` (above `#act-list`) in index.html; `lunchWaiveRequested` global + `toggleLunchWaive()`; reset in `showActivityScreen()`; written in `confirmClockOut()` (`lunch_waive_requested` column) |
| Lunch waive — approval (v42.0) | edit modal `#edit-waive-wrap` (Approve/Deny → `setEditWaive(bool)` / `_renderEditWaive()` / `setupEditWaive(entry)`, `_editWaiveDecision` global); persisted in `saveEdit()` when `_editWaiveDecision!==null` (`lunch_waived` column); hidden in Add-Punch mode. Bulk approve from the gate: `approveAllWaivesFor(empId)` (`_reviewGateWaives`) |
| Lunch waive — engine/surfacing (v42.0) | `paidHours()` skips deduction when `lunchWaived===true`; `isPendingWaive(entry)` = `requested===true && waived==null` (single source for gate/filter/tile); `dbRowToEntry()` maps `lunchWaiveRequested`/`lunchWaived`; supervisor `review` filter `.or(...)` + `refreshSupLive` second count include pending waives; 🍴 status chips in `refreshSupLog`/`refreshMasterLog` |
| Edit punch (existing) | `openEditModal(ref)` / `saveEdit()` / `confirmDeletePunch()` / `deletePunch()`; `#edit-modal-bg` in index.html |
| Manual add punch (v37.0) | `openAddPunchModal(ctx)` + add branch at top of `saveEdit()`; shared edit modal in add mode (`addingPunch` / `addPunchCtx` globals); "+ Add punch" buttons in `#spanel-log` & `#mpanel-log`; `manual_entry` column; amber "✎ Manual" badge in `refreshSupLog`/`refreshMasterLog` |
| Master grouped nav (v38.0) | `switchMasterGroup(group)` / `switchMasterTab(tab)` (rewritten) / `MASTER_TAB_GROUP` + `MASTER_GROUP_DEFAULT`; top tabs `#mtab-overview/manage/reporting/settings`, sub-rows `#msub-manage` / `#msub-reporting` holding `.subnav-btn.msub-btn[data-tab]` in index.html; `.subnav-bar` / `.subnav-btn` in styles.css |
| Pay rules engine | `APP_SETTINGS` (global) / `applySettingsRow()` / `roundTime()` / `applySchedEnd()` / `adjustedTimes()` / `paidHours()` (lunch deduction lives here, v36.2; skipped per-punch when `lunchWaived===true`, v42.0) — near the time helpers (`fmtDt` area) |
| Pay rules settings UI | `refreshSettingsPanel()` / `saveSettings()`; `mtab-settings` + `mpanel-settings` in index.html; `pt_settings` table in Supabase |
| Hours display sites (use paidHours) | `refreshSupLog`, `refreshMasterLog`, `updateExportPreview`, `doMasterExcelZip` (Excel pack), `generatePDF` `consolidate` |
| Excel Pack export (v40.0) | `doMasterExcelZip()` + helpers `_xlB64ToU8` / `_xlSanitize` / `_xlNumericCode` / `_xlRound2`; embedded template in `payroll-template.js` (`window.PAYROLL_TEMPLATE_B64`); ExcelJS+JSZip `<script>` tags in index.html. Replaces the old `doMasterExport` CSV fn. |
| Master export review warning + format picker (v40.1) | `openMasterExportConfirm()` → `showMasterReviewWarning()` / `toggleMasterReviewList()` / `closeMasterReviewModal()` / `masterReviewGoNow()` / `masterReviewExportAnyway()` (`#master-review-modal`) → `showMasterFormatModal()` / `closeMasterFormatModal()` (`#master-format-modal`, holds the 📄 PDF / 📦 Excel Pack buttons). Replaces the old shared `chk1`–`chk4` checklist for the admin path; supervisor's checklist/review-gate unaffected. |
| Quick-set time buttons (v40.1) | `quickSetEditOut(hh,mm)` (Edit Punch — same date as current clock-in) / `quickSetAddTime(fieldId,'today'\|'yesterday',hh,mm)` (Add Manual Punch); button rows `#out-quickset-edit` / `#in-quickset-add` / `#out-quickset-add` in index.html, toggled by `openEditModal()` / `openAddPunchModal()` |
| Needs-review race guard (v40.1) | `_supLogSeq` in `refreshSupLog()`, `_masterLogSeq` in `refreshMasterLog()` — sequence-number guard so a stale, superseded call can't overwrite a newer one's render |
| My Timecard — employee self-edit (v41.0) | `submitTimecardPin()` → `openMyTimecard(emp)` / `closeMyTimecard()` / `renderMyTcList()`; edit & add via shared `openMyTcEdit(dbId)` / `openMyTcAdd()` → `saveMyTcEdit()` (`#mytc-edit-modal-bg`, separate from the supervisor/master `#edit-modal-bg`); `buildMyTcActGrid()`/`toggleMyTcAct()`; "My Timecard" button + `#screen-mytc` in index.html; writes `manual_entry=true` (no new flag); period-lock check queries `submissions` for a `final` row overlapping `getPeriodByOffset(0)`
| Supervisor log filter | `refreshSupLog()` reads `#s-filter-flags` (`''` / `stillin` / `review`) |
| **Timecard stage — data layer (v44.0, schema+signatures changed in Build 3)** | `pt_timecard_status` table (now one row per employee per period **per jobsite**); `TC_STAGE`/`TC_STAGE_RANK` consts; `getTimecardStatus(empId,periodStart,jobsite)` (one site) / `getEmployeeStatusRows(empId,periodStart)` (all of one employee's site-rows, NEW Build 3) / `getAllStatusForPeriod(periodStart)` (→ `{empId:[rows]}`, array-valued since Build 3) / `setTimecardStage(empId,period,stage,jobsite)` (jobsite now REQUIRED) / `stageOf(row)` / `stageAtLeast(stage,target)` / `minStage(rows)` / `maxStage(rows)` (NEW Build 3 aggregate helpers) / `isFullyReadyForExport(rows,sitesWorked)` (NEW Build 3 — sitesWorked param is what makes a worked-but-unsubmitted site correctly block readiness) / `isOutOfSubmission(entry,statusRow)` — all near `isPendingWaive` in app.js |
| **My Timecard submit/pull-back (v44.0, retrofit in Build 3)** | `renderMyTcSubmitBar()` (3 states off `maxStage(myTcStatusRows)`) + `submitMyTimecard()` (auto-clock gate → before/after-period warning → writes `emp_submitted` **per distinct jobsite worked**, `Promise.all`) + `retractMyTimecard()` (resets **every** site-row → `open`); `#mytc-submit-bar` in index.html. Lock in `openMyTimecard()`: `myTcLocked`=`maxStage`≥`sup_submitted`, `myTcEditable`=`myTcStatusRows.length===0`. State: `myTcStatusRows` (array, was `myTcStatus` single row pre-Build-3) / `myTcBusy` / `myTcEditable` |
| **My Timecard running total (v44.0)** | `myTcRunningHours(punches)` → `{hours,pendingWaiveCount}` (completed punches only, optimistic pending-waive, non-mutating); `renderMyTcTotal()` → `#mytc-total` in index.html (with disclaimer line) |
| **Supervisor stage colours + out-of-submission (v44.0, scoped to supervisor's own sites in Build 3)** | `supStatusPeriod()` (log mode → stage period) / `supStageChip(stage)` (grey/amber/green pill) in `refreshSupLog`; per-employee chip now driven by `minStage(mySiteRows)` where `mySiteRows` = that employee's status rows filtered to `activeSup.jobsites`; left-border + "⚠️ After submit" row badges via `isOutOfSubmission` matched per-punch to its own site's row; one `getAllStatusForPeriod` call per refresh (Option A), re-guarded by `_supLogSeq` |
| **Supervisor site-wide submit (v44.0, reworked for per-site pairs in Build 3)** | `submitSiteToOffice()` (period-scoped roster query at `activeSup.jobsites`, builds `{empId,jobsite}` "ready pairs" where that site's row is `emp_submitted`) → confirm → `doSubmitSiteToOffice(readyPairs,...)` (Promise.all `setTimecardStage` per pair); `updateSubmitSummary(empMap,statusMap)` live count (statusMap here is pre-scoped to supervisor's sites, captured as `myStatusMap` during the row-build loop); `#s-submit-site-btn` / `#s-submit-period-label` / `#s-submit-summary` in index.html `#spanel-log` |
| **Supervisor Force Submit (NEW, v44.0 Build 3)** | `forceSubmitEmployee(empId,empName)` — finds this employee's open sites among the supervisor's own jobsites, gates on unresolved auto-clocks/pending waives (alert+block), confirms, writes `emp_submitted` per open site on the employee's behalf. "Force submit" button rendered inline in `refreshSupLog`'s card header when `openSupSites.length>0`. No audit marker. |
| **Supervisor PDF export (now a PREVIEW, v44.0)** | Machinery unchanged (`openExportConfirm`/gate/est/dup/`openChecklist`/`generatePDF`/`doExport` + `submissions` writes) — only wording relabelled to "preview/preliminary". Button `#s-export-btn` demoted to outline; labels set in `setSupPeriod`/`openChecklist`/`closeConfirmModal`; chk3/chk4 reworded in index.html |
| **Admin Submissions panel (REWRITTEN, v44.0 Build 3)** | `refreshSubmissionsPanel()` — jobsite accordions (reuses `emp-card`/`toggleEmpCard`), "X of Y submitted" headers, per-employee failsafe flags + Override button; `setSubPeriod(mode)`/`subStatusPeriod()` (Current/Last selector); `#mpanel-submissions`/`#submissions-list`/`#subbtn-current`/`#subbtn-last`/`#sub-export-all-btn`/`#sub-period-label` in index.html. Replaces the old `submissions`-table-driven list; that old UI + `deleteSubmission()` were removed entirely. |
| **Admin override (NEW, v44.0 Build 3)** | `adminOverrideSite(empId,jobsite,empName)` — same clean-punches gate as Force Submit, pushes one employee's one-site row straight to `sup_submitted` (stands in for both employee + supervisor). No audit marker. |
| **Admin export → stage stamping (NEW, v44.0 Build 3)** | `openSubmissionsExport(scopeType,jobsite)` — eligibility via `isFullyReadyForExport`, scopes `_masterLogs` + Report-tab date fields to the ready employees' full-period punches, opens the shared `#master-format-modal` picker. `_pendingExportStampFn` global — set here, consumed by `doMasterExcelZip()`/`generateMasterPDF()` right after they finish building the file, stamps `exported` on every included employee's site-rows, then refreshes the panel. The ad-hoc Report-tab export never sets this hook, so it never touches `pt_timecard_status`. |
| Version display | `index.html` version badge `<div>` (top-left of `#screen-kiosk`) and `app.js` backup payload (`app_version`) |

---

## 📋 How to Start a New Chat

Paste this at the top of your first message:

> "I'm continuing development on PanoramaTrack. Please read HANDOFF.md and the project files to get up to speed. Here's what I need help with today: [your task]"

---

_Reference & History section last backfilled: July 2, 2026 — v44.0. Current state is Sections 1–4 at the top of this file (v49.3, September 3, 2026)._
