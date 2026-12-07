package main

import (
	"bytes"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
)

func setupTestServer(t *testing.T) (*Server, *httptest.Server) {
	t.Helper()
	dir := t.TempDir()
	dbPath := filepath.Join(dir, "test.db")
	blobDir := filepath.Join(dir, "blobs")
	db, err := sql.Open("sqlite", dbPath)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { _ = db.Close() })

	srv, err := newServer(db, Config{
		DBPath:    dbPath,
		BlobPath:  blobDir,
		AuthToken: "test-secret-token",
	})
	if err != nil {
		t.Fatalf("newServer: %v", err)
	}
	ts := httptest.NewServer(srv.routes())
	t.Cleanup(ts.Close)
	return srv, ts
}

func doSync(t *testing.T, ts *httptest.Server, vaultID string, req SyncRequest) SyncResponse {
	t.Helper()
	body, err := json.Marshal(req)
	if err != nil {
		t.Fatalf("marshal: %v", err)
	}
	httpReq, err := http.NewRequest(http.MethodPost, ts.URL+"/api/v1/vaults/"+vaultID+"/sync", bytes.NewReader(body))
	if err != nil {
		t.Fatalf("new request: %v", err)
	}
	httpReq.Header.Set("Authorization", "Bearer test-secret-token")
	httpReq.Header.Set("Content-Type", "application/json")
	resp, err := http.DefaultClient.Do(httpReq)
	if err != nil {
		t.Fatalf("do sync: %v", err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200, got %d", resp.StatusCode)
	}
	var res SyncResponse
	if err := json.NewDecoder(resp.Body).Decode(&res); err != nil {
		t.Fatalf("decode response: %v", err)
	}
	return res
}

func TestSyncOpaqueRecordsAndSealedCursor(t *testing.T) {
	srv, ts := setupTestServer(t)
	vaultID := strings.Repeat("a", 64)
	recID := strings.Repeat("b", 64)
	payload1 := base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{0x42}, 284))

	res1 := doSync(t, ts, vaultID, SyncRequest{
		Since: "",
		Records: []SyncRecord{
			{ID: recID, BaseEtag: "", Payload: payload1},
		},
	})

	if res1.Cursor == "" || res1.Cursor == "1" {
		t.Fatalf("expected sealed opaque cursor, got %q", res1.Cursor)
	}
	if len(res1.Acked) != 1 || res1.Acked[0].ID != recID || res1.Acked[0].Etag == "" {
		t.Fatalf("unexpected acks: %+v", res1.Acked)
	}
	if len(res1.Records) != 0 {
		t.Fatalf("expected no echoed records, got %d", len(res1.Records))
	}

	res2 := doSync(t, ts, vaultID, SyncRequest{Since: ""})
	if len(res2.Records) != 1 || res2.Records[0].ID != recID || res2.Records[0].Etag != res1.Acked[0].Etag {
		t.Fatalf("unexpected pull records: %+v", res2.Records)
	}
	if res2.Cursor == res1.Cursor {
		t.Fatalf("expected fresh randomized cursor encoding even at same revision")
	}

	res3 := doSync(t, ts, vaultID, SyncRequest{Since: res2.Cursor})
	if len(res3.Records) != 0 {
		t.Fatalf("expected 0 incremental records, got %d", len(res3.Records))
	}

	var storedPayload []byte
	var storedEtag string
	if err := srv.db.QueryRow(`SELECT payload, etag FROM records WHERE vault_id = ? AND id = ?`, vaultID, recID).Scan(&storedPayload, &storedEtag); err != nil {
		t.Fatalf("query stored record: %v", err)
	}
	if len(storedPayload) != 284 || storedEtag != res1.Acked[0].Etag {
		t.Fatalf("unexpected db state")
	}
}

func TestSyncOptimisticConcurrencyConflict(t *testing.T) {
	_, ts := setupTestServer(t)
	vaultID := strings.Repeat("c", 64)
	recID := strings.Repeat("d", 64)
	payloadA := base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{0x11}, 64))
	payloadB := base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{0x22}, 64))
	payloadStale := base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{0x33}, 64))

	resA := doSync(t, ts, vaultID, SyncRequest{
		Records: []SyncRecord{{ID: recID, BaseEtag: "", Payload: payloadA}},
	})
	etag1 := resA.Acked[0].Etag

	resB := doSync(t, ts, vaultID, SyncRequest{
		Since:   resA.Cursor,
		Records: []SyncRecord{{ID: recID, BaseEtag: etag1, Payload: payloadB}},
	})
	etag2 := resB.Acked[0].Etag
	if etag2 == etag1 {
		t.Fatalf("expected new random etag on update")
	}

	resStale := doSync(t, ts, vaultID, SyncRequest{
		Since:   resA.Cursor,
		Records: []SyncRecord{{ID: recID, BaseEtag: etag1, Payload: payloadStale}},
	})
	if len(resStale.Acked) != 0 {
		t.Fatalf("expected stale push to be rejected, got acked: %+v", resStale.Acked)
	}
	if len(resStale.Records) != 1 || resStale.Records[0].Etag != etag2 || resStale.Records[0].Payload != payloadB {
		t.Fatalf("expected current server record returned on conflict: %+v", resStale.Records)
	}
}

func TestSyncTamperedCursorTriggersReset(t *testing.T) {
	_, ts := setupTestServer(t)
	vaultA := strings.Repeat("e", 64)
	vaultB := strings.Repeat("f", 64)
	recID := strings.Repeat("1", 64)
	payload := base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{0x55}, 64))

	resA := doSync(t, ts, vaultA, SyncRequest{
		Records: []SyncRecord{{ID: recID, BaseEtag: "", Payload: payload}},
	})

	resCrossVault := doSync(t, ts, vaultB, SyncRequest{
		Since: resA.Cursor,
	})
	if !resCrossVault.Reset {
		t.Fatalf("expected cross-vault cursor to be rejected with reset=true")
	}

	resTampered := doSync(t, ts, vaultA, SyncRequest{
		Since: "tampered-invalid-cursor",
	})
	if !resTampered.Reset || len(resTampered.Records) != 1 {
		t.Fatalf("expected tampered cursor reset and full record return, got %+v", resTampered)
	}
}

func TestBlobEndpointsOpaqueIDs(t *testing.T) {
	_, ts := setupTestServer(t)
	vaultID := strings.Repeat("2", 64)
	blobID := strings.Repeat("3", 64)
	blobBytes := bytes.Repeat([]byte{0xAB}, 1024)

	putReq, _ := http.NewRequest(http.MethodPut, ts.URL+"/api/v1/vaults/"+vaultID+"/blobs/"+blobID, bytes.NewReader(blobBytes))
	putReq.Header.Set("Authorization", "Bearer test-secret-token")
	putResp, err := http.DefaultClient.Do(putReq)
	if err != nil {
		t.Fatalf("put blob: %v", err)
	}
	putResp.Body.Close()
	if putResp.StatusCode != http.StatusCreated {
		t.Fatalf("expected 201, got %d", putResp.StatusCode)
	}

	getReq, _ := http.NewRequest(http.MethodGet, ts.URL+"/api/v1/vaults/"+vaultID+"/blobs/"+blobID, nil)
	getReq.Header.Set("Authorization", "Bearer test-secret-token")
	getResp, err := http.DefaultClient.Do(getReq)
	if err != nil {
		t.Fatalf("get blob: %v", err)
	}
	defer getResp.Body.Close()
	if getResp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200, got %d", getResp.StatusCode)
	}
	var buf bytes.Buffer
	_, _ = buf.ReadFrom(getResp.Body)
	if !bytes.Equal(buf.Bytes(), blobBytes) {
		t.Fatalf("downloaded blob mismatch")
	}
}
