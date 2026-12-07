package main

import (
	"database/sql"
	"embed"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"io"
	"io/fs"
	"log"
	"math"
	"mime"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	_ "modernc.org/sqlite"
)

//go:embed all:web
var embeddedWeb embed.FS

func init() {
	_ = mime.AddExtensionType(".wasm", "application/wasm")
	_ = mime.AddExtensionType(".js", "text/javascript")
	_ = mime.AddExtensionType(".json", "application/json")
}

type NoteRecord struct {
	ID                  string   `json:"id"`
	VaultID             string   `json:"vault_id"`
	Folder              string   `json:"folder"`
	UpdatedAt           int64    `json:"updated_at"`
	CreatedAt           int64    `json:"created_at"`
	Deleted             bool     `json:"deleted"`
	Nonce               string   `json:"nonce"`
	Ciphertext          string   `json:"ciphertext"`
	Mac                 string   `json:"mac"`
	BlockOrder          []string `json:"block_order"`
	BlockOrderUpdatedAt int64    `json:"block_order_updated_at"`
	TrashedAt           *int64   `json:"trashed_at"`
}

type BlockRecord struct {
	ID         string `json:"id"`
	NoteID     string `json:"note_id"`
	VaultID    string `json:"vault_id"`
	UpdatedAt  int64  `json:"updated_at"`
	Deleted    bool   `json:"deleted"`
	Nonce      string `json:"nonce"`
	Ciphertext string `json:"ciphertext"`
	Mac        string `json:"mac"`
}

type SyncRequest struct {
	Since  int64         `json:"since"`
	Notes  []NoteRecord  `json:"notes"`
	Blocks []BlockRecord `json:"blocks"`
}

type SyncResponse struct {
	Cursor int64         `json:"cursor"`
	Notes  []NoteRecord  `json:"notes"`
	Blocks []BlockRecord `json:"blocks"`
	Reset  bool          `json:"reset,omitempty"`
}

type Server struct {
	db                    *sql.DB
	authToken             string
	dbPath                string
	blobPath              string
	backupPath            string
	backupInterval        time.Duration
	backupRetentionAmount int
	backupRetentionDays   int
	mu                    sync.RWMutex
}

type Config struct {
	Port                  int
	DBPath                string
	AuthToken             string
	BlobPath              string
	BackupEnabled         bool
	BackupPath            string
	BackupIntervalHours   int
	BackupRetentionAmount int
	BackupRetentionDays   int
}

func loadConfig() Config {
	portStr := strings.TrimSpace(os.Getenv("SENSUS_SERVER_PORT"))
	if portStr == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_PORT")
	}
	port, err := strconv.Atoi(portStr)
	if err != nil || port < 1 || port > 65535 {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_PORT: must be an integer between 1 and 65535")
	}

	dbPath := strings.TrimSpace(os.Getenv("SENSUS_SERVER_DB_PATH"))
	if dbPath == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_DB_PATH")
	}
	cleanedDBPath := filepath.Clean(dbPath)
	if info, err := os.Stat(cleanedDBPath); err == nil && info.IsDir() {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_DB_PATH: path is a directory")
	}
	dbDir := filepath.Dir(cleanedDBPath)
	if dbDir != "." && dbDir != "" {
		if err := os.MkdirAll(dbDir, 0755); err != nil {
			log.Fatalf("Could not start server: invalid SENSUS_SERVER_DB_PATH: %v", err)
		}
	}

	blobPath := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BLOB_PATH"))
	if blobPath == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BLOB_PATH")
	}
	cleanedBlobPath := filepath.Clean(blobPath)
	if info, err := os.Stat(cleanedBlobPath); err == nil && !info.IsDir() {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BLOB_PATH: path is not a directory")
	}
	if err := os.MkdirAll(cleanedBlobPath, 0755); err != nil {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BLOB_PATH: %v", err)
	}

	authToken := strings.TrimSpace(os.Getenv("SENSUS_SERVER_AUTH_TOKEN"))
	if authToken == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_AUTH_TOKEN")
	}
	if len(authToken) < 8 {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_AUTH_TOKEN: token must be at least 8 characters")
	}
	if strings.ContainsAny(authToken, " \t\r\n") {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_AUTH_TOKEN: token cannot contain whitespace")
	}

	backupEnabledStr := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BACKUP"))
	if backupEnabledStr == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BACKUP")
	}
	var backupEnabled bool
	switch backupEnabledStr {
	case "true":
		backupEnabled = true
	case "false":
		backupEnabled = false
	default:
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP: must be true or false")
	}

	backupPath := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BACKUP_PATH"))
	if backupPath == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BACKUP_PATH")
	}
	cleanedBackupPath := filepath.Clean(backupPath)
	if info, err := os.Stat(cleanedBackupPath); err == nil && !info.IsDir() {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_PATH: path is not a directory")
	}
	if pathsOverlap(cleanedBlobPath, cleanedBackupPath) || pathsOverlap(cleanedBackupPath, cleanedBlobPath) {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_PATH: path must not overlap SENSUS_SERVER_BLOB_PATH")
	}
	if err := os.MkdirAll(cleanedBackupPath, 0755); err != nil {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_PATH: %v", err)
	}

	backupIntervalHoursStr := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BACKUP_INTERVAL_HOURS"))
	if backupIntervalHoursStr == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BACKUP_INTERVAL_HOURS")
	}
	backupIntervalHours, err := strconv.Atoi(backupIntervalHoursStr)
	if err != nil || backupIntervalHours < 1 {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_INTERVAL_HOURS: must be an integer greater than 0")
	}
	if int64(backupIntervalHours) > math.MaxInt64/int64(time.Hour) {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_INTERVAL_HOURS: value is too large")
	}

	backupRetentionAmountStr := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BACKUP_RETENTION_AMOUNT"))
	if backupRetentionAmountStr == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BACKUP_RETENTION_AMOUNT")
	}
	backupRetentionAmount, err := strconv.Atoi(backupRetentionAmountStr)
	if err != nil || backupRetentionAmount < 1 {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_RETENTION_AMOUNT: must be an integer greater than 0")
	}

	backupRetentionDaysStr := strings.TrimSpace(os.Getenv("SENSUS_SERVER_BACKUP_RETENTION_DAYS"))
	if backupRetentionDaysStr == "" {
		log.Fatalf("Could not start server: missing required environment variable SENSUS_SERVER_BACKUP_RETENTION_DAYS")
	}
	backupRetentionDays, err := strconv.Atoi(backupRetentionDaysStr)
	if err != nil || backupRetentionDays < 1 {
		log.Fatalf("Could not start server: invalid SENSUS_SERVER_BACKUP_RETENTION_DAYS: must be an integer greater than 0")
	}

	return Config{
		Port:                  port,
		DBPath:                cleanedDBPath,
		AuthToken:             authToken,
		BlobPath:              cleanedBlobPath,
		BackupEnabled:         backupEnabled,
		BackupPath:            cleanedBackupPath,
		BackupIntervalHours:   backupIntervalHours,
		BackupRetentionAmount: backupRetentionAmount,
		BackupRetentionDays:   backupRetentionDays,
	}
}

func pathsOverlap(first, second string) bool {
	absFirst, err := filepath.Abs(first)
	if err != nil {
		return false
	}
	absSecond, err := filepath.Abs(second)
	if err != nil {
		return false
	}
	rel, err := filepath.Rel(absFirst, absSecond)
	if err != nil {
		return false
	}
	return rel == "." || (rel != ".." && !strings.HasPrefix(rel, ".."+string(filepath.Separator)))
}

const (
	backupNamePrefix = "backup-"
	backupNameLayout = "20060102T150405.000000000Z"
)

func (s *Server) startBackups() {
	log.Printf("Backups enabled at %s (interval: %dh, retention: %d backups, %d days)", s.backupPath, int(s.backupInterval/time.Hour), s.backupRetentionAmount, s.backupRetentionDays)
	go func() {
		s.runBackup()
		ticker := time.NewTicker(s.backupInterval)
		defer ticker.Stop()
		for range ticker.C {
			s.runBackup()
		}
	}()
}

func (s *Server) runBackup() {
	if err := s.createBackup(); err != nil {
		log.Printf("Could not create backup: %v", err)
	}
	if err := s.pruneBackups(); err != nil {
		log.Printf("Could not prune backups: %v", err)
	}
}

func (s *Server) createBackup() error {
	name := backupNamePrefix + time.Now().UTC().Format(backupNameLayout)
	tempDir := filepath.Join(s.backupPath, ".tmp-"+name)
	finalDir := filepath.Join(s.backupPath, name)
	if err := os.MkdirAll(tempDir, 0755); err != nil {
		return fmt.Errorf("could not create backup directory: %w", err)
	}
	defer os.RemoveAll(tempDir)
	if err := s.backupDatabase(filepath.Join(tempDir, filepath.Base(s.dbPath))); err != nil {
		return fmt.Errorf("could not back up database: %w", err)
	}
	if err := copyTree(s.blobPath, filepath.Join(tempDir, "blobs")); err != nil {
		return fmt.Errorf("could not back up blobs: %w", err)
	}
	if err := os.Rename(tempDir, finalDir); err != nil {
		return fmt.Errorf("could not finalize backup: %w", err)
	}
	log.Printf("Created backup at %s", finalDir)
	return nil
}

func (s *Server) backupDatabase(target string) error {
	_, err := s.db.Exec(`VACUUM INTO ?`, target)
	return err
}

func (s *Server) pruneBackups() error {
	entries, err := os.ReadDir(s.backupPath)
	if err != nil {
		return err
	}
	type backupEntry struct {
		name      string
		createdAt time.Time
	}
	backups := make([]backupEntry, 0)
	for _, entry := range entries {
		if !entry.IsDir() {
			continue
		}
		if strings.HasPrefix(entry.Name(), ".tmp-"+backupNamePrefix) {
			if err := os.RemoveAll(filepath.Join(s.backupPath, entry.Name())); err != nil {
				return err
			}
			log.Printf("Deleted incomplete backup %s", entry.Name())
			continue
		}
		if !strings.HasPrefix(entry.Name(), backupNamePrefix) {
			continue
		}
		createdAt, err := time.Parse(backupNameLayout, strings.TrimPrefix(entry.Name(), backupNamePrefix))
		if err != nil {
			continue
		}
		backups = append(backups, backupEntry{name: entry.Name(), createdAt: createdAt})
	}
	sort.Slice(backups, func(i, j int) bool {
		return backups[i].createdAt.After(backups[j].createdAt)
	})
	cutoff := time.Now().UTC().AddDate(0, 0, -s.backupRetentionDays)
	for index, backup := range backups {
		if index < s.backupRetentionAmount && !backup.createdAt.Before(cutoff) {
			continue
		}
		if err := os.RemoveAll(filepath.Join(s.backupPath, backup.name)); err != nil {
			return err
		}
		log.Printf("Deleted backup %s", backup.name)
	}
	return nil
}

func copyTree(src, dst string) error {
	info, err := os.Stat(src)
	if err != nil {
		return err
	}
	if !info.IsDir() {
		return fmt.Errorf("source is not a directory")
	}
	return filepath.WalkDir(src, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}
		rel, err := filepath.Rel(src, path)
		if err != nil {
			return err
		}
		target := filepath.Join(dst, rel)
		if entry.IsDir() {
			return os.MkdirAll(target, 0755)
		}
		if !entry.Type().IsRegular() || strings.HasPrefix(entry.Name(), "tmp_") {
			return nil
		}
		return copyFile(path, target)
	})
}

func copyFile(src, dst string) error {
	source, err := os.Open(src)
	if err != nil {
		if os.IsNotExist(err) {
			return nil
		}
		return err
	}
	defer source.Close()
	target, err := os.OpenFile(dst, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0644)
	if err != nil {
		return err
	}
	if _, err := io.Copy(target, source); err != nil {
		_ = target.Close()
		return err
	}
	if err := target.Sync(); err != nil {
		_ = target.Close()
		return err
	}
	return target.Close()
}

func main() {
	cfg := loadConfig()

	db, err := sql.Open("sqlite", cfg.DBPath)
	if err != nil {
		log.Fatalf("Could not open database: %v", err)
	}
	defer db.Close()

	if err := initSchema(db); err != nil {
		log.Fatalf("Could not initialize schema: %v", err)
	}

	server := &Server{
		db:                    db,
		authToken:             cfg.AuthToken,
		dbPath:                cfg.DBPath,
		blobPath:              cfg.BlobPath,
		backupPath:            cfg.BackupPath,
		backupInterval:        time.Duration(cfg.BackupIntervalHours) * time.Hour,
		backupRetentionAmount: cfg.BackupRetentionAmount,
		backupRetentionDays:   cfg.BackupRetentionDays,
	}
	if cfg.BackupEnabled {
		server.startBackups()
	} else {
		log.Printf("Backups disabled")
	}

	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/health", server.handleHealth)
	mux.HandleFunc("GET /api/v1/link-preview", server.handleLinkPreview)
	mux.HandleFunc("POST /api/v1/vaults/{vault_id}/sync", server.authMiddleware(server.handleSync))
	mux.HandleFunc("PUT /api/v1/vaults/{vault_id}/blobs/{blob_id}", server.authMiddleware(server.handlePutBlob))
	mux.HandleFunc("GET /api/v1/vaults/{vault_id}/blobs/{blob_id}", server.authMiddleware(server.handleGetBlob))
	mux.HandleFunc("HEAD /api/v1/vaults/{vault_id}/blobs/{blob_id}", server.authMiddleware(server.handleHeadBlob))
	mux.HandleFunc("DELETE /api/v1/vaults/{vault_id}/blobs/{blob_id}", server.authMiddleware(server.handleDeleteBlob))
	mux.HandleFunc("GET /api/v1/vaults/{vault_id}/blobs", server.authMiddleware(server.handleListBlobs))
	mux.Handle("/", webHandler(getWebFS()))

	addr := fmt.Sprintf(":%d", cfg.Port)
	log.Printf("Sensus server listening on %s", addr)
	handler := corsMiddleware(mux)
	if err := http.ListenAndServe(addr, handler); err != nil && !errors.Is(err, http.ErrServerClosed) {
		log.Fatalf("Server stopped: %v", err)
	}
}

func corsMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, HEAD, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, Range")
		w.Header().Set("Access-Control-Expose-Headers", "Content-Range, Content-Length, Accept-Ranges")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func getWebFS() fs.FS {
	if _, err := os.Stat(filepath.Join("build", "web", "index.html")); err == nil {
		return os.DirFS(filepath.Join("build", "web"))
	}
	if _, err := os.Stat(filepath.Join("..", "build", "web", "index.html")); err == nil {
		return os.DirFS(filepath.Join("..", "build", "web"))
	}
	subFS, err := fs.Sub(embeddedWeb, "web")
	if err != nil {
		return embeddedWeb
	}
	return subFS
}

func webHandler(webFS fs.FS) http.Handler {
	fileServer := http.FileServer(http.FS(webFS))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet && r.Method != http.MethodHead {
			http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
			return
		}

		if strings.HasPrefix(r.URL.Path, "/api/") {
			http.NotFound(w, r)
			return
		}

		cleanPath := strings.TrimPrefix(filepath.Clean(r.URL.Path), "/")
		if cleanPath == "" || cleanPath == "." || cleanPath == "index.html" {
			cleanPath = "index.html"
			r.URL.Path = "/"
		}

		f, err := webFS.Open(cleanPath)
		if err == nil {
			stat, statErr := f.Stat()
			_ = f.Close()
			if statErr == nil && !stat.IsDir() {
				fileServer.ServeHTTP(w, r)
				return
			}
		}

		indexFile, err := webFS.Open("index.html")
		if err != nil {
			http.NotFound(w, r)
			return
		}
		_ = indexFile.Close()

		r.URL.Path = "/"
		fileServer.ServeHTTP(w, r)
	})
}

func initSchema(db *sql.DB) error {
	_, _ = db.Exec(`PRAGMA journal_mode = WAL; PRAGMA busy_timeout = 5000; PRAGMA synchronous = NORMAL;`)

	tables := `
	CREATE TABLE IF NOT EXISTS notes (
		id TEXT NOT NULL,
		vault_id TEXT NOT NULL,
		folder TEXT NOT NULL,
		updated_at INTEGER NOT NULL,
		created_at INTEGER NOT NULL,
		deleted INTEGER NOT NULL DEFAULT 0,
		nonce TEXT NOT NULL,
		ciphertext TEXT NOT NULL,
		mac TEXT NOT NULL,
		block_order TEXT NOT NULL DEFAULT '[]',
		block_order_updated_at INTEGER NOT NULL DEFAULT 0,
		trashed_at INTEGER,
		server_rev INTEGER NOT NULL DEFAULT 0,
		PRIMARY KEY (vault_id, id)
	);

	CREATE TABLE IF NOT EXISTS blocks (
		id TEXT NOT NULL,
		note_id TEXT NOT NULL,
		vault_id TEXT NOT NULL,
		updated_at INTEGER NOT NULL,
		deleted INTEGER NOT NULL DEFAULT 0,
		nonce TEXT NOT NULL,
		ciphertext TEXT NOT NULL,
		mac TEXT NOT NULL,
		server_rev INTEGER NOT NULL DEFAULT 0,
		PRIMARY KEY (vault_id, id)
	);

	CREATE TABLE IF NOT EXISTS vault_sequences (
		vault_id TEXT PRIMARY KEY,
		current_rev INTEGER NOT NULL DEFAULT 0
	);
	`
	if _, err := db.Exec(tables); err != nil {
		return err
	}

	indexes := `
	CREATE INDEX IF NOT EXISTS idx_notes_vault_rev ON notes(vault_id, server_rev);
	CREATE INDEX IF NOT EXISTS idx_blocks_vault_rev ON blocks(vault_id, server_rev);
	CREATE INDEX IF NOT EXISTS idx_blocks_vault_note ON blocks(vault_id, note_id);
	`
	_, err := db.Exec(indexes)
	return err
}

func (s *Server) authMiddleware(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		authHeader := r.Header.Get("Authorization")
		if !strings.HasPrefix(authHeader, "Bearer ") {
			http.Error(w, "Missing or invalid authorization header", http.StatusUnauthorized)
			return
		}
		token := strings.TrimPrefix(authHeader, "Bearer ")
		if token != s.authToken {
			http.Error(w, "Unauthorized", http.StatusUnauthorized)
			return
		}
		next(w, r)
	}
}

func (s *Server) handleHealth(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{
		"status": "ok",
		"time":   time.Now().UnixMilli(),
	})
}

type LinkPreviewResponse struct {
	Title       string `json:"title"`
	Description string `json:"description,omitempty"`
	ImageURL    string `json:"imageUrl,omitempty"`
	FaviconURL  string `json:"faviconUrl,omitempty"`
}

func (s *Server) handleLinkPreview(w http.ResponseWriter, r *http.Request) {
	rawURL := strings.TrimSpace(r.URL.Query().Get("url"))
	if rawURL == "" {
		http.Error(w, "Missing url", http.StatusBadRequest)
		return
	}
	target, err := url.Parse(rawURL)
	if err != nil || target.Host == "" || (target.Scheme != "http" && target.Scheme != "https") {
		http.Error(w, "Invalid url", http.StatusBadRequest)
		return
	}
	if err := validatePublicHost(target.Hostname()); err != nil {
		http.Error(w, "URL is not allowed", http.StatusBadRequest)
		return
	}

	client := &http.Client{
		Timeout: 8 * time.Second,
		CheckRedirect: func(req *http.Request, via []*http.Request) error {
			if len(via) >= 5 {
				return fmt.Errorf("too many redirects")
			}
			return validatePublicHost(req.URL.Hostname())
		},
	}
	req, err := http.NewRequestWithContext(r.Context(), http.MethodGet, target.String(), nil)
	if err != nil {
		http.Error(w, "Invalid url", http.StatusBadRequest)
		return
	}
	req.Header.Set("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
	req.Header.Set("Accept", "text/html,application/xhtml+xml")

	resp, err := client.Do(req)
	if err != nil {
		http.Error(w, "Could not fetch url", http.StatusBadGateway)
		return
	}
	defer resp.Body.Close()

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		http.Error(w, fmt.Sprintf("Upstream returned %d", resp.StatusCode), http.StatusBadGateway)
		return
	}

	body, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		http.Error(w, "Could not read url", http.StatusBadGateway)
		return
	}

	base := resp.Request.URL
	page := string(body)
	title := strings.TrimSpace(html.UnescapeString(firstNonEmpty(
		extractMeta(page, "og:title"),
		extractMeta(page, "twitter:title"),
		extractTitle(page),
		base.Host,
	)))
	if title == "" {
		http.Error(w, "No title", http.StatusBadGateway)
		return
	}
	description := strings.TrimSpace(html.UnescapeString(firstNonEmpty(
		extractMeta(page, "og:description"),
		extractMeta(page, "description"),
	)))
	imageURL := resolveURL(base, strings.TrimSpace(html.UnescapeString(firstNonEmpty(
		extractMeta(page, "og:image"),
		extractMeta(page, "twitter:image"),
	))))
	faviconURL := resolveURL(base, strings.TrimSpace(html.UnescapeString(extractFavicon(page))))
	if faviconURL == "" {
		faviconURL = base.Scheme + "://" + base.Host + "/favicon.ico"
	}

	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(LinkPreviewResponse{
		Title:       title,
		Description: description,
		ImageURL:    imageURL,
		FaviconURL:  faviconURL,
	})
}

func firstNonEmpty(values ...string) string {
	for _, value := range values {
		if strings.TrimSpace(value) != "" {
			return value
		}
	}
	return ""
}

func extractMeta(body, key string) string {
	escaped := regexp.QuoteMeta(key)
	patterns := []string{
		`(?is)<meta\s+property=["']` + escaped + `["']\s+content=["']([^"']*)["']`,
		`(?is)<meta\s+content=["']([^"']*)["']\s+property=["']` + escaped + `["']`,
		`(?is)<meta\s+name=["']` + escaped + `["']\s+content=["']([^"']*)["']`,
		`(?is)<meta\s+content=["']([^"']*)["']\s+name=["']` + escaped + `["']`,
	}
	for _, pattern := range patterns {
		if match := regexp.MustCompile(pattern).FindStringSubmatch(body); len(match) > 1 {
			return match[1]
		}
	}
	return ""
}

func extractTitle(body string) string {
	match := regexp.MustCompile(`(?is)<title[^>]*>(.*?)</title>`).FindStringSubmatch(body)
	if len(match) > 1 {
		return match[1]
	}
	return ""
}

func extractFavicon(body string) string {
	patterns := []string{
		`(?is)<link\s+[^>]*rel=["'](?:shortcut\s+)?icon["'][^>]*href=["']([^"']+)["']`,
		`(?is)<link\s+[^>]*href=["']([^"']+)["'][^>]*rel=["'](?:shortcut\s+)?icon["']`,
		`(?is)<link\s+[^>]*rel=["']apple-touch-icon["'][^>]*href=["']([^"']+)["']`,
		`(?is)<link\s+[^>]*href=["']([^"']+)["'][^>]*rel=["']apple-touch-icon["']`,
	}
	for _, pattern := range patterns {
		if match := regexp.MustCompile(pattern).FindStringSubmatch(body); len(match) > 1 {
			return match[1]
		}
	}
	return ""
}

func resolveURL(base *url.URL, raw string) string {
	if raw == "" {
		return ""
	}
	ref, err := url.Parse(raw)
	if err != nil {
		return ""
	}
	return base.ResolveReference(ref).String()
}

func validatePublicHost(host string) error {
	if host == "" {
		return fmt.Errorf("empty host")
	}
	ips, err := net.LookupIP(host)
	if err != nil {
		return err
	}
	for _, ip := range ips {
		if ip.IsLoopback() || ip.IsPrivate() || ip.IsLinkLocalUnicast() || ip.IsLinkLocalMulticast() || ip.IsUnspecified() || ip.IsMulticast() {
			return fmt.Errorf("private address")
		}
	}
	return nil
}

func (s *Server) fetchRemoteNotes(vaultID string, since int64) ([]NoteRecord, error) {
	noteRows, err := s.db.Query(`
		SELECT id, vault_id, folder, updated_at, created_at, deleted, nonce, ciphertext, mac, block_order, block_order_updated_at, trashed_at
		FROM notes
		WHERE vault_id = ? AND server_rev > ?
	`, vaultID, since)
	if err != nil {
		return nil, err
	}
	defer noteRows.Close()

	remoteNotes := make([]NoteRecord, 0)
	for noteRows.Next() {
		var n NoteRecord
		var delInt int
		var blockOrderStr string
		var trashedAt sql.NullInt64
		if err := noteRows.Scan(&n.ID, &n.VaultID, &n.Folder, &n.UpdatedAt, &n.CreatedAt, &delInt, &n.Nonce, &n.Ciphertext, &n.Mac, &blockOrderStr, &n.BlockOrderUpdatedAt, &trashedAt); err != nil {
			continue
		}
		if trashedAt.Valid {
			value := trashedAt.Int64
			n.TrashedAt = &value
		}
		n.Deleted = delInt == 1
		_ = json.Unmarshal([]byte(blockOrderStr), &n.BlockOrder)
		remoteNotes = append(remoteNotes, n)
	}
	return remoteNotes, noteRows.Err()
}

func (s *Server) fetchRemoteBlocks(vaultID string, since int64) ([]BlockRecord, error) {
	blockRows, err := s.db.Query(`
		SELECT id, note_id, vault_id, updated_at, deleted, nonce, ciphertext, mac
		FROM blocks
		WHERE vault_id = ? AND server_rev > ?
	`, vaultID, since)
	if err != nil {
		return nil, err
	}
	defer blockRows.Close()

	remoteBlocks := make([]BlockRecord, 0)
	for blockRows.Next() {
		var b BlockRecord
		var delInt int
		if err := blockRows.Scan(&b.ID, &b.NoteID, &b.VaultID, &b.UpdatedAt, &delInt, &b.Nonce, &b.Ciphertext, &b.Mac); err != nil {
			continue
		}
		b.Deleted = delInt == 1
		remoteBlocks = append(remoteBlocks, b)
	}
	return remoteBlocks, blockRows.Err()
}

func (s *Server) handleSync(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	if vaultID == "" {
		http.Error(w, "Vault ID is required", http.StatusBadRequest)
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 100*1024*1024)

	var req SyncRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, fmt.Sprintf("Could not decode payload: %v", err), http.StatusBadRequest)
		return
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	var currentRev int64 = 0
	_ = s.db.QueryRow(`SELECT current_rev FROM vault_sequences WHERE vault_id = ?`, vaultID).Scan(&currentRev)

	isReset := false
	if req.Since > currentRev {
		req.Since = 0
		isReset = true
	}

	if len(req.Notes) == 0 && len(req.Blocks) == 0 {
		remoteNotes, err := s.fetchRemoteNotes(vaultID, req.Since)
		if err != nil {
			http.Error(w, "Could not query notes", http.StatusInternalServerError)
			return
		}

		remoteBlocks, err := s.fetchRemoteBlocks(vaultID, req.Since)
		if err != nil {
			http.Error(w, "Could not query blocks", http.StatusInternalServerError)
			return
		}

		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(SyncResponse{
			Cursor: currentRev,
			Notes:  remoteNotes,
			Blocks: remoteBlocks,
			Reset:  isReset,
		})
		return
	}

	tx, err := s.db.Begin()
	if err != nil {
		http.Error(w, "Could not start database transaction", http.StatusInternalServerError)
		return
	}
	defer tx.Rollback()

	for _, n := range req.Notes {
		var existingUpdatedAt int64
		var existingBlockOrderUpdatedAt int64
		var existingBlockOrder string
		row := tx.QueryRow(`SELECT updated_at, block_order_updated_at, block_order FROM notes WHERE vault_id = ? AND id = ?`, vaultID, n.ID)
		err := row.Scan(&existingUpdatedAt, &existingBlockOrderUpdatedAt, &existingBlockOrder)
		if errors.Is(err, sql.ErrNoRows) {
			currentRev++
			blockOrderJSON, _ := json.Marshal(n.BlockOrder)
			delInt := 0
			if n.Deleted {
				delInt = 1
			}
			_, err = tx.Exec(`
				INSERT INTO notes (id, vault_id, folder, updated_at, created_at, deleted, nonce, ciphertext, mac, block_order, block_order_updated_at, trashed_at, server_rev)
				VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
			`, n.ID, vaultID, n.Folder, n.UpdatedAt, n.CreatedAt, delInt, n.Nonce, n.Ciphertext, n.Mac, string(blockOrderJSON), n.BlockOrderUpdatedAt, n.TrashedAt, currentRev)
			if err != nil {
				http.Error(w, "Could not insert note", http.StatusInternalServerError)
				return
			}
		} else if err == nil {
			metaUpdated := n.UpdatedAt > existingUpdatedAt
			orderUpdated := n.BlockOrderUpdatedAt > existingBlockOrderUpdatedAt
			if metaUpdated || orderUpdated {
				currentRev++
				effUpdatedAt := existingUpdatedAt
				effNonce := n.Nonce
				effCiphertext := n.Ciphertext
				effMac := n.Mac
				effFolder := n.Folder
				effDeleted := 0
				if n.Deleted {
					effDeleted = 1
				}

				effTrashedAt := n.TrashedAt

				if !metaUpdated {
					var curNonce, curCipher, curMac, curFolder string
					var curDel int
					var curTrashedAt sql.NullInt64
					_ = tx.QueryRow(`SELECT nonce, ciphertext, mac, folder, deleted, trashed_at FROM notes WHERE vault_id = ? AND id = ?`, vaultID, n.ID).Scan(&curNonce, &curCipher, &curMac, &curFolder, &curDel, &curTrashedAt)
					effNonce = curNonce
					effCiphertext = curCipher
					effMac = curMac
					effFolder = curFolder
					effDeleted = curDel
					if curTrashedAt.Valid {
						value := curTrashedAt.Int64
						effTrashedAt = &value
					} else {
						effTrashedAt = nil
					}
				} else {
					effUpdatedAt = n.UpdatedAt
				}

				effBlockOrderUpdatedAt := existingBlockOrderUpdatedAt
				effBlockOrder := existingBlockOrder
				if orderUpdated {
					effBlockOrderUpdatedAt = n.BlockOrderUpdatedAt
					bJSON, _ := json.Marshal(n.BlockOrder)
					effBlockOrder = string(bJSON)
				}

				_, err = tx.Exec(`
					UPDATE notes SET
						folder = ?,
						updated_at = ?,
						deleted = ?,
						nonce = ?,
						ciphertext = ?,
						mac = ?,
						block_order = ?,
						block_order_updated_at = ?,
						trashed_at = ?,
						server_rev = ?
					WHERE vault_id = ? AND id = ?
				`, effFolder, effUpdatedAt, effDeleted, effNonce, effCiphertext, effMac, effBlockOrder, effBlockOrderUpdatedAt, effTrashedAt, currentRev, vaultID, n.ID)
				if err != nil {
					http.Error(w, "Could not update note", http.StatusInternalServerError)
					return
				}
			}
		} else {
			http.Error(w, "Could not query note", http.StatusInternalServerError)
			return
		}
	}

	for _, b := range req.Blocks {
		var existingUpdatedAt int64
		row := tx.QueryRow(`SELECT updated_at FROM blocks WHERE vault_id = ? AND id = ?`, vaultID, b.ID)
		err := row.Scan(&existingUpdatedAt)
		if errors.Is(err, sql.ErrNoRows) {
			currentRev++
			delInt := 0
			if b.Deleted {
				delInt = 1
			}
			_, err = tx.Exec(`
				INSERT INTO blocks (id, note_id, vault_id, updated_at, deleted, nonce, ciphertext, mac, server_rev)
				VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
			`, b.ID, b.NoteID, vaultID, b.UpdatedAt, delInt, b.Nonce, b.Ciphertext, b.Mac, currentRev)
			if err != nil {
				http.Error(w, "Could not insert block", http.StatusInternalServerError)
				return
			}
		} else if err == nil {
			if b.UpdatedAt > existingUpdatedAt {
				currentRev++
				delInt := 0
				if b.Deleted {
					delInt = 1
				}
				_, err = tx.Exec(`
					UPDATE blocks SET
						note_id = ?,
						updated_at = ?,
						deleted = ?,
						nonce = ?,
						ciphertext = ?,
						mac = ?,
						server_rev = ?
					WHERE vault_id = ? AND id = ?
				`, b.NoteID, b.UpdatedAt, delInt, b.Nonce, b.Ciphertext, b.Mac, currentRev, vaultID, b.ID)
				if err != nil {
					http.Error(w, "Could not update block", http.StatusInternalServerError)
					return
				}
			}
		} else {
			http.Error(w, "Could not query block", http.StatusInternalServerError)
			return
		}
	}

	_, err = tx.Exec(`
		INSERT INTO vault_sequences (vault_id, current_rev) VALUES (?, ?)
		ON CONFLICT(vault_id) DO UPDATE SET current_rev = excluded.current_rev
	`, vaultID, currentRev)
	if err != nil {
		http.Error(w, "Could not update sequence", http.StatusInternalServerError)
		return
	}

	if err := tx.Commit(); err != nil {
		http.Error(w, "Could not commit transaction", http.StatusInternalServerError)
		return
	}

	remoteNotes, err := s.fetchRemoteNotes(vaultID, req.Since)
	if err != nil {
		http.Error(w, "Could not query notes", http.StatusInternalServerError)
		return
	}

	remoteBlocks, err := s.fetchRemoteBlocks(vaultID, req.Since)
	if err != nil {
		http.Error(w, "Could not query blocks", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(SyncResponse{
		Cursor: currentRev,
		Notes:  remoteNotes,
		Blocks: remoteBlocks,
		Reset:  isReset,
	})
}

func (s *Server) getBlobPath(vaultID, blobID string) (string, error) {
	if vaultID == "" || strings.Contains(vaultID, "/") || strings.Contains(vaultID, "\\") || strings.Contains(vaultID, "..") {
		return "", errors.New("invalid vault_id")
	}
	if blobID == "" || strings.Contains(blobID, "/") || strings.Contains(blobID, "\\") || strings.Contains(blobID, "..") {
		return "", errors.New("invalid blob_id")
	}
	vaultDir := filepath.Join(s.blobPath, vaultID)
	return filepath.Join(vaultDir, blobID), nil
}

func (s *Server) handlePutBlob(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	blobID := r.PathValue("blob_id")

	targetPath, err := s.getBlobPath(vaultID, blobID)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	vaultDir := filepath.Dir(targetPath)
	if err := os.MkdirAll(vaultDir, 0755); err != nil {
		http.Error(w, "Could not create vault blobs directory", http.StatusInternalServerError)
		return
	}

	tempPath := filepath.Join(vaultDir, fmt.Sprintf("tmp_%s_%d", blobID, time.Now().UnixNano()))
	tempFile, err := os.OpenFile(tempPath, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0644)
	if err != nil {
		http.Error(w, "Could not create temporary blob file", http.StatusInternalServerError)
		return
	}

	written, err := io.Copy(tempFile, r.Body)
	if err != nil {
		tempFile.Close()
		os.Remove(tempPath)
		http.Error(w, "Could not write blob data", http.StatusInternalServerError)
		return
	}

	if err := tempFile.Sync(); err != nil {
		tempFile.Close()
		os.Remove(tempPath)
		http.Error(w, "Could not sync temporary blob file", http.StatusInternalServerError)
		return
	}

	if err := tempFile.Close(); err != nil {
		os.Remove(tempPath)
		http.Error(w, "Could not close temporary blob file", http.StatusInternalServerError)
		return
	}

	if err := os.Rename(tempPath, targetPath); err != nil {
		os.Remove(tempPath)
		http.Error(w, "Could not persist blob file", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusCreated)
	_ = json.NewEncoder(w).Encode(map[string]any{
		"blob_id": blobID,
		"size":    written,
	})
}

func (s *Server) handleGetBlob(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	blobID := r.PathValue("blob_id")

	targetPath, err := s.getBlobPath(vaultID, blobID)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	file, err := os.Open(targetPath)
	if err != nil {
		if os.IsNotExist(err) {
			http.Error(w, "Blob not found", http.StatusNotFound)
			return
		}
		http.Error(w, "Could not open blob", http.StatusInternalServerError)
		return
	}
	defer file.Close()

	info, err := file.Stat()
	if err != nil {
		http.Error(w, "Could not stat blob", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/octet-stream")
	w.Header().Set("Accept-Ranges", "bytes")
	http.ServeContent(w, r, blobID, info.ModTime(), file)
}

func (s *Server) handleHeadBlob(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	blobID := r.PathValue("blob_id")

	targetPath, err := s.getBlobPath(vaultID, blobID)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	info, err := os.Stat(targetPath)
	if err != nil {
		if os.IsNotExist(err) {
			http.Error(w, "Blob not found", http.StatusNotFound)
			return
		}
		http.Error(w, "Could not stat blob", http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/octet-stream")
	w.Header().Set("Content-Length", strconv.FormatInt(info.Size(), 10))
	w.Header().Set("Accept-Ranges", "bytes")
	w.WriteHeader(http.StatusOK)
}

func (s *Server) handleDeleteBlob(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	blobID := r.PathValue("blob_id")

	targetPath, err := s.getBlobPath(vaultID, blobID)
	if err != nil {
		http.Error(w, err.Error(), http.StatusBadRequest)
		return
	}

	if err := os.Remove(targetPath); err != nil && !os.IsNotExist(err) {
		http.Error(w, "Could not delete blob", http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusOK)
}

type BlobItem struct {
	ID   string `json:"id"`
	Size int64  `json:"size"`
}

func (s *Server) handleListBlobs(w http.ResponseWriter, r *http.Request) {
	vaultID := r.PathValue("vault_id")
	if vaultID == "" || strings.Contains(vaultID, "/") || strings.Contains(vaultID, "\\") || strings.Contains(vaultID, "..") {
		http.Error(w, "Invalid vault_id", http.StatusBadRequest)
		return
	}

	vaultDir := filepath.Join(s.blobPath, vaultID)
	entries, err := os.ReadDir(vaultDir)
	if err != nil && !os.IsNotExist(err) {
		http.Error(w, "Could not read vault blobs directory", http.StatusInternalServerError)
		return
	}

	blobs := make([]BlobItem, 0)
	for _, entry := range entries {
		if entry.IsDir() || strings.HasPrefix(entry.Name(), "tmp_") {
			continue
		}
		info, err := entry.Info()
		if err != nil {
			continue
		}
		blobs = append(blobs, BlobItem{
			ID:   entry.Name(),
			Size: info.Size(),
		})
	}

	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{
		"blobs": blobs,
	})
}
