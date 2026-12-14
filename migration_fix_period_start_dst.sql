-- v49.21: repair pay-period keys written while the old period calculator had its DST bug.
--
-- The bug: getPeriodByOffset() worked in device-local milliseconds from a May (daylight-time)
-- anchor. After clocks fell back on Nov 1 2026 every period came out starting on the SUNDAY
-- before the real Monday start (e.g. "Nov 29 – Dec 13" instead of "Nov 30 – Dec 13"), so rows
-- saved since then carry a Sunday period_start and a 15-day span. v49.21 computes periods in
-- whole Calgary days, so it looks these rows up by the correct Monday — they must be moved.
--
-- Rule: a real period is Mon..Sun = 13 days apart. Any row whose period_end - period_start = 14
-- and whose start is a Sunday is a buggy key → move period_start forward one day.
-- Idempotent: safe to run more than once (re-run it a day or two after deploying, to catch any
-- rows written by phones still running the old version).
--
-- STEP 1 — preview (read-only). Run this first and look at the counts.
select 'pt_timecard_status' as tbl, count(*) as rows_to_fix from public.pt_timecard_status
  where period_end - period_start = 14 and extract(isodow from period_start) = 7
union all
select 'pt_timecard_notes', count(*) from public.pt_timecard_notes
  where period_end - period_start = 14 and extract(isodow from period_start) = 7
union all
select 'submissions', count(*) from public.submissions
  where period_end::date - period_start::date = 14 and extract(isodow from period_start::date) = 7;

-- Rows that would collide with an existing correct (Monday) row — should be 0. If not, stop and
-- look at those rows before running step 2.
select 'pt_timecard_status' as tbl, s.employee_id, s.jobsite, s.period_start
  from public.pt_timecard_status s
  where s.period_end - s.period_start = 14 and extract(isodow from s.period_start) = 7
    and exists (select 1 from public.pt_timecard_status m
                where m.employee_id = s.employee_id and m.jobsite = s.jobsite
                  and m.period_start = s.period_start + 1)
union all
select 'pt_timecard_notes', n.employee_id, null, n.period_start
  from public.pt_timecard_notes n
  where n.period_end - n.period_start = 14 and extract(isodow from n.period_start) = 7
    and exists (select 1 from public.pt_timecard_notes m
                where m.employee_id = n.employee_id and m.period_start = n.period_start + 1);

-- STEP 2 — the fix. Collisions (if any) are skipped, never overwritten.
begin;

update public.pt_timecard_status s
   set period_start = s.period_start + 1
 where s.period_end - s.period_start = 14
   and extract(isodow from s.period_start) = 7
   and not exists (select 1 from public.pt_timecard_status m
                   where m.employee_id = s.employee_id and m.jobsite = s.jobsite
                     and m.period_start = s.period_start + 1);

update public.pt_timecard_notes n
   set period_start = n.period_start + 1
 where n.period_end - n.period_start = 14
   and extract(isodow from n.period_start) = 7
   and not exists (select 1 from public.pt_timecard_notes m
                   where m.employee_id = n.employee_id and m.period_start = n.period_start + 1);

update public.submissions
   set period_start = (period_start::date + 1)
 where period_end::date - period_start::date = 14
   and extract(isodow from period_start::date) = 7;

commit;
