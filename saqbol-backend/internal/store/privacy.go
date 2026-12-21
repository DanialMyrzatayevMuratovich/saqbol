package store

import (
	"context"
	"errors"
	"time"

	"github.com/jackc/pgx/v5"
)

// DeleteForUser deletes one of userID's checked messages with its detections
// and feedback (NFR-12). The user's report on the sender number is rebuilt from
// what is left, so a deleted message no longer moves the number's reputation.
// It returns ErrNotFound when the message does not exist or belongs to another
// user.
func (r *MessageRepo) DeleteForUser(ctx context.Context, userID, messageID string) error {
	return pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		// The delete locks the message first, as feedback does (message, then
		// number), so a concurrent feedback request cannot deadlock with it.
		var number *string
		err := tx.QueryRow(ctx, `
			DELETE FROM messages
			WHERE id = $1 AND user_id = $2
			RETURNING source_number`,
			messageID, userID,
		).Scan(&number)
		if errors.Is(err, pgx.ErrNoRows) {
			return ErrNotFound
		}
		if err != nil || number == nil || *number == "" {
			return err
		}
		return rebuildNumberReport(ctx, tx, *number, userID)
	})
}

// Delete removes the account and everything stored for it (NFR-12): messages
// with their detections, feedback, call sessions, number reports and consent
// records go with the user (ON DELETE CASCADE). The numbers the user reported
// are recounted, so the user's reports stop counting at once. It returns
// ErrNotFound when the user does not exist.
func (r *UserRepo) Delete(ctx context.Context, userID string) error {
	return pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		// Messages first, then numbers, the order feedback takes its locks in.
		if _, err := tx.Exec(ctx, `SELECT 1 FROM messages WHERE user_id = $1 FOR UPDATE`, userID); err != nil {
			return err
		}

		rows, err := tx.Query(ctx, `SELECT number FROM number_reports WHERE user_id = $1 ORDER BY number`, userID)
		if err != nil {
			return err
		}
		numbers, err := pgx.CollectRows(rows, pgx.RowTo[string])
		if err != nil {
			return err
		}
		// One lock order for every caller (by number) keeps two deletions that
		// share numbers from deadlocking.
		for _, number := range numbers {
			if _, err := tx.Exec(ctx, `SELECT 1 FROM numbers WHERE number = $1 FOR UPDATE`, number); err != nil {
				return err
			}
		}

		tag, err := tx.Exec(ctx, `DELETE FROM users WHERE id = $1`, userID)
		if err != nil {
			return err
		}
		if tag.RowsAffected() == 0 {
			return ErrNotFound
		}
		for _, number := range numbers {
			if err := recountNumber(ctx, tx, number, false); err != nil {
				return err
			}
		}
		return nil
	})
}

// Purged counts what PurgeOlderThan deleted.
type Purged struct {
	Messages     int64
	CallSessions int64
}

// PurgeOlderThan deletes checked messages (with their detections and feedback)
// and call sessions created before cutoff: the retention period of NFR-12.
// Users' reports on sender numbers stay: they hold no message text, and the
// number's reputation is built from them.
func (s *Store) PurgeOlderThan(ctx context.Context, cutoff time.Time) (Purged, error) {
	var purged Purged
	tag, err := s.pool.Exec(ctx, `DELETE FROM messages WHERE created_at < $1`, cutoff)
	if err != nil {
		return purged, err
	}
	purged.Messages = tag.RowsAffected()
	tag, err = s.pool.Exec(ctx, `DELETE FROM call_sessions WHERE started_at < $1`, cutoff)
	if err != nil {
		return purged, err
	}
	purged.CallSessions = tag.RowsAffected()
	return purged, nil
}
