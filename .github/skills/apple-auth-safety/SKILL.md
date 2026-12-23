---
name: apple-auth-safety
description: Preserve device-code login, Keychain privacy and cancellation-safe sign-out in Apple streaming apps.
---

# Apple authentication safety

For an explicitly requested vulnerability review, use the host's designated
security-review workflow if available. These notes are implementation guidance,
not a claim that the app is vulnerability-free.

- Use Microsoft device-code login on the official Microsoft browser page. Never
  receive or embed the user's password. An OAuth client ID is public metadata,
  not a client secret; do not invent a replacement or claim verified publisher
  ownership without evidence.
- Store tokens in Keychain. Do not log request/response bodies, authorization
  headers, device codes, refresh/access tokens, URLs containing credentials or
  live account exports. Surface operation and HTTP status without auth payloads.
- Local sign-out does not revoke the app's Microsoft authorization. Explain this
  distinction. HTTPS transport and static review do not prove zero compromise.

## Sign-out race

Cancellation alone is not credential deletion. A network exchange can ignore
cancellation long enough to finish writing tokens after sign-out.

1. Invalidate visible auth state immediately and advance a session generation.
2. Prevent new sign-in, restore, refresh and cloud-connect token work during
   cleanup.
3. Register task handles before suspension on their owning actor.
4. Cancel and drain every credential writer before deleting Keychain entries.
   Do not hold an actor lock while waiting for work that needs the same lock.
5. Reject stale session generations after async boundaries.
6. Check Keychain deletion status, treating only item-not-found as harmless.
7. Persist a cleanup-pending marker until deletion succeeds. Retry before
   restoring or signing in after a failure or process termination.
8. Surface deletion failure and keep sign-in disabled while cleanup is active.

Use deterministic stub auth services to hold an exchange open across sign-out,
finish it after cancellation, and assert credentials are deleted last and the
old account does not reappear. Test deletion failure followed by app restoration.
Do not inspect live tokens or simulate sign-out against the user's active account.
