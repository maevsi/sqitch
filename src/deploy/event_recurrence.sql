BEGIN;

-- The event row is the iCalendar (RFC 5545) VEVENT of a series: `start` is its DTSTART, `"end"` its DTEND and `time_zone` its TZID.
-- These columns add the recurrence properties RRULE, RDATE and EXDATE. PostgreSQL cannot expand a rule, so the instances are materialized into `vibetype.event_occurrence` by whoever writes the event.
-- The rule is validated by its shape only, by regular expressions inline in the CHECK constraints, so that every role that writes events can do so without needing EXECUTE on a helper function.
ALTER TABLE vibetype.event
  ADD COLUMN recurrence_dates TIMESTAMP WITH TIME ZONE[],
  ADD COLUMN recurrence_exception_dates TIMESTAMP WITH TIME ZONE[],
  ADD COLUMN recurrence_rule TEXT,
  ADD CONSTRAINT event_recurrence_dates_check CHECK (
    cardinality(recurrence_dates) BETWEEN 1 AND 1000
    AND array_position(recurrence_dates, NULL) IS NULL
  ),
  ADD CONSTRAINT event_recurrence_exception_dates_check CHECK (
    cardinality(recurrence_exception_dates) BETWEEN 1 AND 1000
    AND array_position(recurrence_exception_dates, NULL) IS NULL
  ),
  -- Appending a semicolon lets the expanded regular expression list each rule part only once.
  ADD CONSTRAINT event_recurrence_rule_check CHECK (
    char_length(recurrence_rule) <= 1000
    AND recurrence_rule ~ '(^|;)FREQ='
    AND recurrence_rule !~ '(^|;)([A-Z]+)=.*;\2='
    AND (recurrence_rule || ';') ~ '(?x)
      ^(
        (
            FREQ=(SECONDLY|MINUTELY|HOURLY|DAILY|WEEKLY|MONTHLY|YEARLY)
          | UNTIL=[0-9]{8}(T[0-9]{6}Z?)?
          | COUNT=[1-9][0-9]*
          | INTERVAL=[1-9][0-9]*
          | BYSECOND=([0-5]?[0-9]|60)(,([0-5]?[0-9]|60))*
          | BYMINUTE=[0-5]?[0-9](,[0-5]?[0-9])*
          | BYHOUR=([01]?[0-9]|2[0-3])(,([01]?[0-9]|2[0-3]))*
          | BYDAY=([+-]?(0?[1-9]|[1-4][0-9]|5[0-3]))?(MO|TU|WE|TH|FR|SA|SU)(,([+-]?(0?[1-9]|[1-4][0-9]|5[0-3]))?(MO|TU|WE|TH|FR|SA|SU))*
          | BYMONTHDAY=[+-]?(0?[1-9]|[12][0-9]|3[01])(,[+-]?(0?[1-9]|[12][0-9]|3[01]))*
          | BYYEARDAY=[+-]?(0{0,2}[1-9]|0?[1-9][0-9]|[12][0-9]{2}|3[0-5][0-9]|36[0-6])(,[+-]?(0{0,2}[1-9]|0?[1-9][0-9]|[12][0-9]{2}|3[0-5][0-9]|36[0-6]))*
          | BYWEEKNO=[+-]?(0?[1-9]|[1-4][0-9]|5[0-3])(,[+-]?(0?[1-9]|[1-4][0-9]|5[0-3]))*
          | BYMONTH=(0?[1-9]|1[0-2])(,(0?[1-9]|1[0-2]))*
          | BYSETPOS=[+-]?(0{0,2}[1-9]|0?[1-9][0-9]|[12][0-9]{2}|3[0-5][0-9]|36[0-6])(,[+-]?(0{0,2}[1-9]|0?[1-9][0-9]|[12][0-9]{2}|3[0-5][0-9]|36[0-6]))*
          | WKST=(MO|TU|WE|TH|FR|SA|SU)
        );
      )+$'
  ),
  ADD CONSTRAINT event_recurrence_rule_until_count_check CHECK (
    NOT (recurrence_rule ~ '(^|;)UNTIL=' AND recurrence_rule ~ '(^|;)COUNT=')
  );

COMMENT ON COLUMN vibetype.event.recurrence_dates IS E'Additional start dates and times of the event''s instances, besides those its recurrence rule produces (RDATE in RFC 5545). `NULL` when there are none, otherwise 1 to 1,000 entries without `NULL` elements. Each instance lasts as long as the event itself.';
COMMENT ON COLUMN vibetype.event.recurrence_exception_dates IS E'Start dates and times excluded from the event''s instances, which the recurrence rule or the recurrence dates would otherwise produce (EXDATE in RFC 5545). `NULL` when there are none, otherwise 1 to 1,000 entries without `NULL` elements.';
COMMENT ON COLUMN vibetype.event.recurrence_rule IS E'The rule by which the event repeats, as the value of an RFC 5545 RRULE property without the `RRULE:` prefix, e.g. `FREQ=WEEKLY;BYDAY=TU;UNTIL=20271231T235959Z`. `NULL` for an event that does not repeat. The event''s start, end and time zone are the first instance (DTSTART, DTEND and TZID).\n\nThe database checks the rule''s shape only, not its meaning: it must name a frequency (`FREQ`), use only the rule parts `FREQ`, `UNTIL`, `COUNT`, `INTERVAL`, `BYSECOND`, `BYMINUTE`, `BYHOUR`, `BYDAY`, `BYMONTHDAY`, `BYYEARDAY`, `BYWEEKNO`, `BYMONTH`, `BYSETPOS` and `WKST` in upper case, each at most once and with a value in its range, end either by `UNTIL` or by `COUNT` but not both, and not exceed 1,000 characters.\n\nThe database does not expand the rule: whoever writes the event also writes its instances to `event_occurrence`.';
COMMENT ON CONSTRAINT event_recurrence_dates_check ON vibetype.event IS 'Ensures that the recurrence dates hold 1 to 1,000 entries and no `NULL` element.';
COMMENT ON CONSTRAINT event_recurrence_exception_dates_check ON vibetype.event IS 'Ensures that the recurrence exception dates hold 1 to 1,000 entries and no `NULL` element.';
COMMENT ON CONSTRAINT event_recurrence_rule_check ON vibetype.event IS 'Ensures that the recurrence rule has the shape of an RFC 5545 RRULE value: a frequency, only known rule parts in upper case, each at most once and with a value in its range, and at most 1,000 characters.';
COMMENT ON CONSTRAINT event_recurrence_rule_until_count_check ON vibetype.event IS 'Ensures that the recurrence rule does not use both UNTIL and COUNT, which RFC 5545 forbids.';

-- `event` has column level grants, so the new columns need their own.
GRANT INSERT (recurrence_dates, recurrence_exception_dates, recurrence_rule) ON TABLE vibetype.event TO vibetype_account;
GRANT UPDATE (recurrence_dates, recurrence_exception_dates, recurrence_rule) ON TABLE vibetype.event TO vibetype_account;

COMMIT;
