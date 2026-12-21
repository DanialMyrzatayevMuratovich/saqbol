package store

import (
	"context"
	"errors"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// reputationStep is how far one user moves a number's risk score: up when they
// report it as a scam, down when they say it is not one. A user has one report
// per number (number_reports), so no account can move a score by more than
// this, however many times it checks or gives feedback.
const reputationStep = 0.2

type NumberRepo struct {
	pool *pgxpool.Pool
}

func (r *NumberRepo) Get(ctx context.Context, number string) (NumberReputation, error) {
	var rep NumberReputation
	err := r.pool.QueryRow(ctx, `
		SELECT number, reports_count, risk_score, last_reported
		FROM numbers WHERE number = $1`, number,
	).Scan(&rep.Number, &rep.ReportsCount, &rep.RiskScore, &rep.LastReported)
	if errors.Is(err, pgx.ErrNoRows) {
		return NumberReputation{}, ErrNotFound
	}
	if err != nil {
		return NumberReputation{}, err
	}
	return rep, nil
}

// ReportScam counts a scam verdict on a message from number that userID
// checked. It counts only while the user has no report on the number: a repeat
// check changes nothing, and the user's own feedback is never overridden.
func (r *NumberRepo) ReportScam(ctx context.Context, number, userID string) error {
	if number == "" {
		return nil
	}
	return pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		return setNumberReport(ctx, tx, number, userID, true, false)
	})
}

// setNumberReport stores whether userID reports number as a scam and, if that
// changed, recounts the number's reputation. With replace false an existing
// report is kept as it is.
func setNumberReport(ctx context.Context, tx pgx.Tx, number, userID string, scam, replace bool) error {
	// The numbers row is the lock for its reports: a concurrent change to the
	// same number waits here until this transaction commits, so every recount
	// sees all committed reports and none is lost.
	if _, err := tx.Exec(ctx, `
		INSERT INTO numbers (number) VALUES ($1)
		ON CONFLICT (number) DO NOTHING`, number,
	); err != nil {
		return err
	}
	if _, err := tx.Exec(ctx, `SELECT 1 FROM numbers WHERE number = $1 FOR UPDATE`, number); err != nil {
		return err
	}

	query := `
		INSERT INTO number_reports (number, user_id, scam) VALUES ($1, $2, $3)
		ON CONFLICT (number, user_id) DO NOTHING`
	if replace {
		query = `
		INSERT INTO number_reports (number, user_id, scam) VALUES ($1, $2, $3)
		ON CONFLICT (number, user_id) DO UPDATE
			SET scam = EXCLUDED.scam, updated_at = now()
			WHERE number_reports.scam <> EXCLUDED.scam`
	}
	tag, err := tx.Exec(ctx, query, number, userID, scam)
	if err != nil || tag.RowsAffected() == 0 {
		return err
	}

	// reports_count is the number of users who report the number as a scam;
	// risk_score adds a step for each of them and takes one off for each user
	// who says it is not a scam, kept within [0, 1].
	_, err = tx.Exec(ctx, `
		UPDATE numbers SET
			reports_count = s.scam,
			risk_score = LEAST(1, GREATEST(0, $2::numeric * (s.scam - s.not_scam))),
			last_reported = now()
		FROM (
			SELECT count(*) FILTER (WHERE scam) AS scam,
			       count(*) FILTER (WHERE NOT scam) AS not_scam
			FROM number_reports
			WHERE number = $1
		) s
		WHERE numbers.number = $1`,
		number, reputationStep,
	)
	return err
}
