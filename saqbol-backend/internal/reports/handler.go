package reports

import (
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/saqbol/backend/internal/httpx"
	"github.com/saqbol/backend/internal/store"
)

type CreateRequest struct {
	// Checked as a UUID here: a malformed id would otherwise fail inside
	// PostgreSQL and come back as a 500.
	MessageID string `json:"message_id" binding:"required,uuid"`
	Feedback  string `json:"feedback" binding:"required,oneof=confirmed false_positive"`
}

type Handler struct {
	store *store.Store
}

func NewHandler(dataStore *store.Store) *Handler {
	return &Handler{store: dataStore}
}

func (h *Handler) Register(router gin.IRoutes) {
	router.POST("/reports", h.create)
}

// create stores the caller's feedback on one of their messages. The first
// feedback on a message is 201 Created; a repeated or changed one updates the
// same report and is 200 OK with its id.
func (h *Handler) create(c *gin.Context) {
	var req CreateRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, err.Error())
		return
	}

	report, err := h.store.Reports.Save(c.Request.Context(), httpx.UserID(c), req.MessageID, req.Feedback)
	if errors.Is(err, store.ErrNotFound) {
		httpx.Error(c, http.StatusNotFound, "message not found")
		return
	}
	if err != nil {
		httpx.Error(c, http.StatusInternalServerError, "failed to save report")
		return
	}

	if !report.Created {
		httpx.OK(c, gin.H{"id": report.ID})
		return
	}
	httpx.Created(c, gin.H{"id": report.ID})
}
