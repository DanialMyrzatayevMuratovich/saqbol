package store

import (
	"context"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
)

// Consent is a user's recorded agreement to a version of the consent text
// (NFR-13).
type Consent struct {
	ID          string    `json:"id"`
	TextVersion string    `json:"text_version"`
	Scope       string    `json:"scope"`
	RecordedAt  time.Time `json:"recorded_at"`
}

type ConsentRepo struct {
	pool *pgxpool.Pool
}

// Record stores that userID agreed to textVersion of the consent text for
// scope. The time is the server's, so it can serve as proof.
func (r *ConsentRepo) Record(ctx context.Context, userID, textVersion, scope string) (Consent, error) {
	var consent Consent
	err := r.pool.QueryRow(ctx, `
		INSERT INTO consents (user_id, text_version, scope)
		VALUES ($1, $2, $3)
		RETURNING id::text, text_version, scope, recorded_at`,
		userID, textVersion, scope,
	).Scan(&consent.ID, &consent.TextVersion, &consent.Scope, &consent.RecordedAt)
	return consent, err
}

// ListByUser returns the user's consent records, newest first.
func (r *ConsentRepo) ListByUser(ctx context.Context, userID string) ([]Consent, error) {
	rows, err := r.pool.Query(ctx, `
		SELECT id::text, text_version, scope, recorded_at
		FROM consents
		WHERE user_id = $1
		ORDER BY recorded_at DESC, id DESC`,
		userID,
	)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	consents := []Consent{}
	for rows.Next() {
		var consent Consent
		if err := rows.Scan(&consent.ID, &consent.TextVersion, &consent.Scope, &consent.RecordedAt); err != nil {
			return nil, err
		}
		consents = append(consents, consent)
	}
	return consents, rows.Err()
}
