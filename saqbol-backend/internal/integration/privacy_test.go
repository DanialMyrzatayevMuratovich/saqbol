package integration

import (
	"context"
	"net/http"
	"testing"
	"time"
)

// NFR-13: the server keeps who agreed to which version of the consent text,
// and when.
func TestConsentIsRecorded(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000401")
	other, _ := a.register("+77000000402")

	before := time.Now().Add(-time.Minute)
	created := a.expect(a.call("POST", "/api/v1/consents", owner, map[string]string{
		"text_version": "2026-12-22", "scope": "messages_and_calls",
	}), http.StatusCreated)
	if created["text_version"] != "2026-12-22" || created["scope"] != "messages_and_calls" || created["id"] == "" {
		t.Fatalf("unexpected consent record: %v", created)
	}
	recorded, err := time.Parse(time.RFC3339Nano, created["recorded_at"].(string))
	if err != nil || recorded.Before(before) {
		t.Fatalf("recorded_at %v is not the server time of the request (%v)", created["recorded_at"], err)
	}

	list := a.expect(a.call("GET", "/api/v1/consents", owner, nil), http.StatusOK)["items"].([]any)
	if len(list) != 1 || list[0].(map[string]any)["id"] != created["id"] {
		t.Fatalf("owner should see exactly the one record, got %v", list)
	}
	if others := a.expect(a.call("GET", "/api/v1/consents", other, nil), http.StatusOK)["items"].([]any); len(others) != 0 {
		t.Fatalf("another user must not see the record, got %v", others)
	}

	a.expect(a.call("POST", "/api/v1/consents", owner, map[string]string{"scope": "messages_and_calls"}), http.StatusBadRequest)
	a.expect(a.call("POST", "/api/v1/consents", owner, map[string]string{"text_version": "2026-12-22", "scope": "everything"}), http.StatusBadRequest)
	a.expect(a.call("POST", "/api/v1/consents", "", map[string]string{"text_version": "2026-12-22", "scope": "messages_and_calls"}), http.StatusUnauthorized)
}

// NFR-12: a user deletes one checked message; it leaves the history with its
// verdict and feedback, and nobody else can delete it.
func TestDeleteAMessage(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000411")
	other, _ := a.register("+77000000412")

	kept := a.expect(a.call("POST", "/api/v1/sms/check", owner, map[string]string{"text": safeText}), http.StatusOK)
	gone := a.expect(a.call("POST", "/api/v1/sms/check", owner, map[string]string{"text": scamText}), http.StatusOK)
	a.expect(a.call("POST", "/api/v1/reports", owner, map[string]string{"message_id": gone["message_id"].(string), "feedback": "confirmed"}), http.StatusCreated)

	path := "/api/v1/history/" + gone["message_id"].(string)
	a.expect(a.call("DELETE", path, other, nil), http.StatusNotFound)
	a.expect(a.call("DELETE", path, owner, nil), http.StatusNoContent)
	a.expect(a.call("DELETE", path, owner, nil), http.StatusNotFound)
	a.expect(a.call("DELETE", "/api/v1/history/not-a-uuid", owner, nil), http.StatusBadRequest)
	a.expect(a.call("DELETE", path, "", nil), http.StatusUnauthorized)

	items := a.expect(a.call("GET", "/api/v1/history", owner, nil), http.StatusOK)["items"].([]any)
	if len(items) != 1 || items[0].(map[string]any)["id"] != kept["message_id"] {
		t.Fatalf("history should keep only the other message, got %v", items)
	}
	expectReportRows(t, gone["message_id"], 0)
	expectQueryCount(t, `SELECT count(*) FROM detections WHERE message_id = $1`, gone["message_id"], 0)
}

// A deleted message no longer moves its sender's reputation, but the user's
// other checks of the same number still count.
func TestDeletingAMessageWithdrawsItsReport(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000421")
	const number = "+77015550421"
	scam := map[string]string{"text": scamText, "source_number": number}

	first := a.expect(a.call("POST", "/api/v1/sms/check", owner, scam), http.StatusOK)
	second := a.expect(a.call("POST", "/api/v1/sms/check", owner, scam), http.StatusOK)
	a.expectReputation(owner, number, 0.2, 1)

	a.expect(a.call("DELETE", "/api/v1/history/"+first["message_id"].(string), owner, nil), http.StatusNoContent)
	a.expectReputation(owner, number, 0.2, 1)

	a.expect(a.call("DELETE", "/api/v1/history/"+second["message_id"].(string), owner, nil), http.StatusNoContent)
	a.expectReputation(owner, number, 0, 0)
}

// After a "false alarm" on one message and its deletion, the user's scam
// verdict on another check of the number counts again.
func TestDeletingFeedbackFallsBackToTheVerdict(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000431")
	const number = "+77015550431"
	scam := map[string]string{"text": scamText, "source_number": number}

	a.expect(a.call("POST", "/api/v1/sms/check", owner, scam), http.StatusOK)
	disputed := a.expect(a.call("POST", "/api/v1/sms/check", owner, scam), http.StatusOK)
	a.expect(a.call("POST", "/api/v1/reports", owner, map[string]string{"message_id": disputed["message_id"].(string), "feedback": "false_positive"}), http.StatusCreated)
	a.expectReputation(owner, number, 0, 0)

	a.expect(a.call("DELETE", "/api/v1/history/"+disputed["message_id"].(string), owner, nil), http.StatusNoContent)
	a.expectReputation(owner, number, 0.2, 1)
}

// NFR-12: deleting the account removes everything stored for the user at once,
// recounts the numbers they reported, ends their sessions and frees the phone.
func TestDeleteTheAccount(t *testing.T) {
	a := newAPI(t, 0)
	const phone = "+77000000441"
	leaving, refresh := a.register(phone)
	staying, _ := a.register("+77000000442")
	const number = "+77015550441"
	scam := map[string]string{"text": scamText, "source_number": number}

	check := a.expect(a.call("POST", "/api/v1/sms/check", leaving, scam), http.StatusOK)
	a.expect(a.call("POST", "/api/v1/reports", leaving, map[string]string{"message_id": check["message_id"].(string), "feedback": "confirmed"}), http.StatusCreated)
	a.expect(a.call("POST", "/api/v1/call/analyze", leaving, map[string]string{"transcript": scamText}), http.StatusOK)
	a.expect(a.call("POST", "/api/v1/consents", leaving, map[string]string{"text_version": "2026-12-22", "scope": "messages_and_calls"}), http.StatusCreated)
	a.expect(a.call("POST", "/api/v1/sms/check", staying, scam), http.StatusOK)
	a.expectReputation(staying, number, 0.4, 2)

	var userID string
	if err := pool.QueryRow(context.Background(), `SELECT id::text FROM users WHERE phone = $1`, phone).Scan(&userID); err != nil {
		t.Fatalf("find user: %v", err)
	}

	a.expect(a.call("DELETE", "/api/v1/account", leaving, nil), http.StatusNoContent)

	for _, table := range []string{"messages", "reports", "call_sessions", "consents", "number_reports"} {
		expectQueryCount(t, `SELECT count(*) FROM `+table+` WHERE user_id = $1`, userID, 0)
	}
	expectQueryCount(t, `SELECT count(*) FROM users WHERE id = $1`, userID, 0)
	a.expectReputation(staying, number, 0.2, 1)

	a.expect(a.call("POST", "/api/v1/auth/refresh", "", map[string]string{"refresh_token": refresh}), http.StatusUnauthorized)
	a.expect(a.call("POST", "/api/v1/auth/login", "", map[string]string{"phone": phone, "password": "secret123"}), http.StatusUnauthorized)
	a.expect(a.call("DELETE", "/api/v1/account", "", nil), http.StatusUnauthorized)
	a.register(phone)
}

// NFR-12: messages and call sessions older than the retention period are
// deleted; newer ones stay.
func TestRetentionPurgeDeletesOnlyOldData(t *testing.T) {
	a := newAPI(t, 0)
	owner, _ := a.register("+77000000451")
	old := a.expect(a.call("POST", "/api/v1/sms/check", owner, map[string]string{"text": safeText}), http.StatusOK)
	recent := a.expect(a.call("POST", "/api/v1/sms/check", owner, map[string]string{"text": scamText}), http.StatusOK)
	oldCall := a.expect(a.call("POST", "/api/v1/call/analyze", owner, map[string]string{"transcript": safeText}), http.StatusOK)
	a.expect(a.call("POST", "/api/v1/call/analyze", owner, map[string]string{"transcript": scamText}), http.StatusOK)

	ctx := context.Background()
	if _, err := pool.Exec(ctx, `UPDATE messages SET created_at = now() - interval '400 days' WHERE id = $1`, old["message_id"]); err != nil {
		t.Fatalf("age message: %v", err)
	}
	if _, err := pool.Exec(ctx, `UPDATE call_sessions SET started_at = now() - interval '400 days' WHERE id = $1`, oldCall["session_id"]); err != nil {
		t.Fatalf("age call: %v", err)
	}

	purged, err := dataStore.PurgeOlderThan(ctx, time.Now().AddDate(0, 0, -365))
	if err != nil {
		t.Fatalf("purge: %v", err)
	}
	if purged.Messages != 1 || purged.CallSessions != 1 {
		t.Fatalf("expected 1 message and 1 call session purged, got %+v", purged)
	}
	expectQueryCount(t, `SELECT count(*) FROM messages WHERE id = $1`, recent["message_id"], 1)
	expectQueryCount(t, `SELECT count(*) FROM messages WHERE id = $1`, old["message_id"], 0)
}

func expectQueryCount(t *testing.T, query string, arg any, want int) {
	t.Helper()
	var count int
	if err := pool.QueryRow(context.Background(), query, arg).Scan(&count); err != nil || count != want {
		t.Fatalf("%s [%v]: expected %d rows, got %d (%v)", query, arg, want, count, err)
	}
}
