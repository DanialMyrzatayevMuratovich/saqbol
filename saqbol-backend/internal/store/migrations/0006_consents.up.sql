-- SAQ-107, NFR-13: proof of consent. When a user agrees in the app, the server
-- keeps who agreed, when, to which version of the consent text and to what
-- (Law No. 94-V "On personal data and their protection", Article 8 p. 4 and
-- Article 25 p. 2 sub-p. 5: the operator must be able to prove the consent).
-- The record lives as long as the account.
CREATE TABLE consents (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    text_version text NOT NULL,
    scope        text NOT NULL,
    recorded_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_consents_user ON consents(user_id);

-- SAQ-107, NFR-12: checked messages and call sessions are deleted after the
-- retention period; the daily purge finds them by date.
CREATE INDEX idx_messages_created ON messages(created_at);
CREATE INDEX idx_call_sessions_started ON call_sessions(started_at);
