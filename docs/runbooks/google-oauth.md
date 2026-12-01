# Google OAuth

| Field | Value |
|-------|-------|
| Type | runbook |
| Audience | operators |
| Status | active |
| Source of truth | this document |
| Last reviewed | 2026-12-01 |

## Purpose

Prepare the Google OAuth client the Gmail and Calendar servers use, and sign in or sign in again.

## Preconditions

- A Google Cloud project with the Gmail API and the Google Calendar API enabled
- An OAuth client of type **Web application**

## Inputs And Access

| Input | Where it goes |
|---|---|
| OAuth client JSON | `~/.google-mcp/client_secret.json` before the first install. After that, the server's state directory |
| Authorized redirect URIs | The OAuth client in the Cloud Console |

## Procedure

1. In the Cloud Console, add one authorized redirect URI per Google server port, then save:

   ```text
   http://localhost:18100/oauth2callback
   http://localhost:18200/oauth2callback
   ```

   The console notes that changes can take from five minutes to a few hours to apply.
2. Download the client JSON and place it at the import path from [install.md](install.md), then install.
3. Sign in from a client: call the server's `start_google_auth` tool, or call any tool and follow the authorization URL it returns. Open the URL in a browser on the same machine. Google redirects to the server's own port, and the server stores the token in its state directory
4. Repeat for the other Google server. Each server keeps its own token, so Gmail and Calendar can use different Google accounts

Signing in again works the same way. Token refresh does not use the redirect URI, so a changed port matters only for the next sign-in.

## Verification

Call a read-only tool such as listing Gmail labels or calendars with the signed-in account's address.

## Rollback

Revoke the app's access from the Google account's security settings. The server then returns an authorization URL on the next call.

## Failure Modes

| Symptom | Cause | Action |
|---|---|---|
| `redirect_uri_mismatch` | The port is not registered, or the console change has not applied yet | Register the exact URI from step 1 and wait |
| Browser cannot reach `localhost:<port>` | The browser runs on another machine, or the service is stopped | Sign in from a browser on the machine that runs the service |
| Signed in with the wrong account | Browser picked the active Google session | Revoke, then sign in again choosing the account explicitly |
