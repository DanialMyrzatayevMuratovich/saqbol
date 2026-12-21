-- SAQ-109: one user moves a number's reputation at most once (BUG-02), and a
-- user keeps one feedback per message (BUG-05).

-- Every feedback request used to add a row. Keep the newest one per user and
-- message, then make the pair unique.
DELETE FROM reports AS older
USING reports AS newer
WHERE older.user_id = newer.user_id
  AND older.message_id = newer.message_id
  AND (older.created_at, older.id) < (newer.created_at, newer.id);

CREATE UNIQUE INDEX reports_user_message_key ON reports (user_id, message_id);

-- What each user says about a sender number: scam (a scam verdict on one of
-- their checks from it, or "confirmed" feedback) or not scam ("false_positive"
-- feedback). numbers.reports_count and risk_score are counted from these rows.
CREATE TABLE number_reports (
    number     text NOT NULL REFERENCES numbers(number) ON DELETE CASCADE,
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    scam       boolean NOT NULL,
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (number, user_id)
);

CREATE INDEX idx_number_reports_user ON number_reports(user_id);

-- Rebuild these rows from the history the old counters came from. A user's
-- newest feedback on a message from the number decides; without feedback, a
-- scam verdict on one of their checks from it counts as scam.
INSERT INTO numbers (number)
SELECT DISTINCT m.source_number
FROM messages m
WHERE m.source_number IS NOT NULL
  AND (m.verdict = 'scam' OR EXISTS (SELECT 1 FROM reports r WHERE r.message_id = m.id))
ON CONFLICT (number) DO NOTHING;

INSERT INTO number_reports (number, user_id, scam, updated_at)
SELECT DISTINCT ON (m.source_number, r.user_id)
       m.source_number, r.user_id, r.feedback = 'confirmed', r.created_at
FROM reports r
JOIN messages m ON m.id = r.message_id
WHERE m.source_number IS NOT NULL
ORDER BY m.source_number, r.user_id, r.created_at DESC, r.id DESC;

INSERT INTO number_reports (number, user_id, scam, updated_at)
SELECT source_number, user_id, true, max(created_at)
FROM messages
WHERE verdict = 'scam' AND source_number IS NOT NULL
GROUP BY source_number, user_id
ON CONFLICT (number, user_id) DO NOTHING;

-- Recount every number the way the backend now does (reputationStep in
-- store/numbers.go, 0.2 per user). Scores pushed up by repeated checks or
-- repeated feedback drop to what distinct users support.
UPDATE numbers SET
    reports_count = (
        SELECT count(*) FROM number_reports v
        WHERE v.number = numbers.number AND v.scam
    ),
    risk_score = LEAST(1.0, GREATEST(0.0, 0.2 * (
        SELECT count(*) FILTER (WHERE v.scam) - count(*) FILTER (WHERE NOT v.scam)
        FROM number_reports v
        WHERE v.number = numbers.number
    )));
