package store

import (
	"context"
	"errors"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// reputationStep is how far one user moves a number's risk score. A user has
// one report per number (number_reports), so no account can move a score by
// more than this, however many times it checks.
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
// check changes nothing.
func (r *NumberRepo) ReportScam(ctx context.Context, number, userID string) error {
	if number == "" {
		return nil
	}
	return pgx.BeginFunc(ctx, r.pool, func(tx pgx.Tx) error {
		return setNumberReport(ctx, tx, number, userID)
	})
}

// setNumberReport records that userID reports number as a scam, unless the user
// already has a report on it, and then recounts the number's reputation.
func setNumberReport(ctx context.Context, tx pgx.Tx, number, userID string) error {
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

	tag, err := tx.Exec(ctx, `
		INSERT INTO number_reports (number, user_id, scam) VALUES ($1, $2, true)
		ON CONFLICT (number, user_id) DO NOTHING`,
		number, userID,
	)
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

func (r *NumberRepo) RegisterScam(ctx context.Context, number string, increment float64) error {
	if number == "" {
		return nil
	}
	_, err := r.pool.Exec(ctx, `
		INSERT INTO numbers (number, reports_count, risk_score, last_reported)
		VALUES ($1, 1, LEAST(1.0, $2), now())
		ON CONFLICT (number) DO UPDATE SET
			reports_count = numbers.reports_count + 1,
			risk_score = LEAST(1.0, numbers.risk_score + $2),
			last_reported = now()`,
		number, increment,
	)
	return err
}

func (r *NumberRepo) RegisterFalsePositive(ctx context.Context, number string, decrement float64) error {
	if number == "" {
		return nil
	}
	_, err := r.pool.Exec(ctx, `
		UPDATE numbers SET
			risk_score = GREATEST(0.0, risk_score - $2),
			last_reported = now()
		WHERE number = $1`,
		number, decrement,
	)
	return err
}
