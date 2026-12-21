package store

import (
	"context"
	"errors"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// feedbackConfirmed is the report_feedback value that confirms a scam; the
// other one, false_positive, marks a false alarm.
const feedbackConfirmed = "confirmed"

type ReportRepo struct {
	pool *pgxpool.Pool
}

// SavedReport is a user's feedback on one of their messages.
type SavedReport struct {
	ID string
	// Created is false when the user had already given feedback on the message
	// and this request repeated or replaced it.
	Created bool
}

// Save keeps one feedback per user and message: a new request replaces the
// stored feedback. When the feedback changes and the message has a sender
// number, the user's report on that number follows it: "confirmed" reports it
// as a scam, "false_positive" as not a scam. Repeating the stored feedback
// changes nothing. Save returns ErrNotFound when the message does not exist or
// belongs to another user.
func (r *ReportRepo) Save(ctx context.Context, userID, messageID, feedback string) (SavedReport, error) {
	var saved SavedReport
	err := pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		// Locking the message saves feedback on it one request at a time, so
		// each request sees the feedback the previous one stored.
		var number string
		err := tx.QueryRow(ctx, `
			SELECT COALESCE(source_number, '') FROM messages
			WHERE id = $1 AND user_id = $2
			FOR UPDATE`,
			messageID, userID,
		).Scan(&number)
		if errors.Is(err, pgx.ErrNoRows) {
			return ErrNotFound
		}
		if err != nil {
			return err
		}

		var previous string
		err = tx.QueryRow(ctx, `
			SELECT id::text, feedback::text FROM reports
			WHERE user_id = $1 AND message_id = $2`,
			userID, messageID,
		).Scan(&saved.ID, &previous)
		switch {
		case errors.Is(err, pgx.ErrNoRows):
			saved.Created = true
			err = tx.QueryRow(ctx, `
				INSERT INTO reports (user_id, message_id, feedback)
				VALUES ($1, $2, $3::report_feedback)
				RETURNING id::text`,
				userID, messageID, feedback,
			).Scan(&saved.ID)
		case err != nil:
			return err
		case previous == feedback:
			return nil
		default:
			_, err = tx.Exec(ctx, `
				UPDATE reports SET feedback = $2::report_feedback, created_at = now()
				WHERE id = $1`,
				saved.ID, feedback,
			)
		}
		if err != nil || number == "" {
			return err
		}
		return setNumberReport(ctx, tx, number, userID, feedback == feedbackConfirmed, true)
	})
	return saved, err
}
