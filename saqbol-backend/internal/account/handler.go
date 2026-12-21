// Package account lets a user prove and manage their consent and delete their
// data (NFR-12, NFR-13; Law No. 94-V, Articles 8, 18 and 25).
package account

import (
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/saqbol/backend/internal/httpx"
	"github.com/saqbol/backend/internal/store"
)

// ScopeMessagesAndCalls is what the app asks consent for: message texts and
// call transcripts are sent to SaqBol for checking and kept in the history.
const ScopeMessagesAndCalls = "messages_and_calls"

type Handler struct {
	store *store.Store
}

func NewHandler(dataStore *store.Store) *Handler {
	return &Handler{store: dataStore}
}

func (h *Handler) Register(router gin.IRoutes) {
	router.POST("/consents", h.recordConsent)
	router.GET("/consents", h.listConsents)
	router.DELETE("/account", h.deleteAccount)
}

type consentRequest struct {
	TextVersion string `json:"text_version" binding:"required,max=32"`
	Scope       string `json:"scope" binding:"required,oneof=messages_and_calls"`
}

// recordConsent stores that the caller agreed to a version of the consent text.
// The app sends it after the first login, or again when the text changes.
func (h *Handler) recordConsent(c *gin.Context) {
	var req consentRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, err.Error())
		return
	}
	consent, err := h.store.Consents.Record(c.Request.Context(), httpx.UserID(c), req.TextVersion, req.Scope)
	if err != nil {
		httpx.Error(c, http.StatusInternalServerError, "failed to record consent")
		return
	}
	httpx.Created(c, consent)
}

func (h *Handler) listConsents(c *gin.Context) {
	consents, err := h.store.Consents.ListByUser(c.Request.Context(), httpx.UserID(c))
	if err != nil {
		httpx.Error(c, http.StatusInternalServerError, "failed to load consents")
		return
	}
	httpx.OK(c, gin.H{"items": consents})
}

// deleteAccount removes the caller's account and all their data at once. The
// refresh session stops working with the user; the access token in hand
// expires within its 15 minutes, and the app logs out right away.
func (h *Handler) deleteAccount(c *gin.Context) {
	err := h.store.Users.Delete(c.Request.Context(), httpx.UserID(c))
	if errors.Is(err, store.ErrNotFound) {
		httpx.Error(c, http.StatusNotFound, "account not found")
		return
	}
	if err != nil {
		httpx.Error(c, http.StatusInternalServerError, "failed to delete account")
		return
	}
	c.Status(http.StatusNoContent)
}
