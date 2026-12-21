-- SAQ-110: the backend now stores and looks up phones as +7XXXXXXXXXX
-- (BUG-06). Rewrite phones saved earlier in another spelling of a Kazakhstan
-- number (8..., 7..., with spaces, dashes or parentheses) to that form, so
-- their owners can still log in. If the +7 form already belongs to another
-- account (the duplicates BUG-06 allowed), the phone is left as it is; of
-- several such spellings of one number only the oldest account is rewritten.
-- Anything that is not a Kazakhstan number is left as it is too.
WITH candidates AS (
    SELECT id, created_at, regexp_replace(phone, '[[:space:]()-]', '', 'g') AS compact
    FROM users
    WHERE phone !~ '^\+7[0-9]{10}$'
), normalised AS (
    SELECT DISTINCT ON (phone) id, phone
    FROM (
        SELECT id, created_at, '+7' || right(compact, 10) AS phone
        FROM candidates
        WHERE compact ~ '^(\+7|8|7)[0-9]{10}$'
    ) c
    ORDER BY phone, created_at, id
)
UPDATE users SET phone = normalised.phone
FROM normalised
WHERE users.id = normalised.id
  AND NOT EXISTS (SELECT 1 FROM users other WHERE other.phone = normalised.phone);
