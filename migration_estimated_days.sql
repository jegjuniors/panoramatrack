-- v50.0 — Estimated future days (holiday early payroll)
-- Run in the Supabase SQL editor BEFORE deploying v50.0.
--
-- An estimated day is an ordinary punch row with is_estimate = true and its planned
-- clock_in / clock_out. When the employee clocks in that day the app updates the same row
-- (real time, is_estimate = false). Purely additive: every existing row defaults to false.
--
-- `punches` already exists, so no new Data API GRANTs are needed (see HANDOFF.md →
-- "Supabase Data API grants").

ALTER TABLE punches ADD COLUMN IF NOT EXISTS is_estimate boolean NOT NULL DEFAULT false;

-- Clock-in looks up "this employee's estimate today" on every punch-in; keep that cheap.
CREATE INDEX IF NOT EXISTS punches_estimate_emp_day_idx
  ON punches (employee_id, clock_in)
  WHERE is_estimate;

-- Check: should return 0 rows right after running (nothing is an estimate yet).
-- SELECT id, employee_name, clock_in FROM punches WHERE is_estimate;
