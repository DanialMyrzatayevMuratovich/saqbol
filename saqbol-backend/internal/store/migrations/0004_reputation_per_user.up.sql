-- SAQ-109: one user moves a number's reputation at most once (BUG-02).

-- What each user says about a sender number: scam or not scam.
-- numbers.reports_count and risk_score are counted from these rows.
CREATE TABLE number_reports (
    number     text NOT NULL REFERENCES numbers(number) ON DELETE CASCADE,
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    scam       boolean NOT NULL,
    updated_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (number, user_id)
);

CREATE INDEX idx_number_reports_user ON number_reports(user_id);

-- Rebuild these rows from the history the old counters came from: a scam
-- verdict on one of a user's checks from the number counts as scam.
INSERT INTO numbers (number)
SELECT DISTINCT source_number
FROM messages
WHERE verdict = 'scam' AND source_number IS NOT NULL
ON CONFLICT (number) DO NOTHING;

INSERT INTO number_reports (number, user_id, scam, updated_at)
SELECT source_number, user_id, true, max(created_at)
FROM messages
WHERE verdict = 'scam' AND source_number IS NOT NULL
GROUP BY source_number, user_id;

-- Recount every number the way the backend now does (reputationStep in
-- store/numbers.go, 0.2 per user). Scores pushed up by repeated checks drop to
-- what distinct users support.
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
