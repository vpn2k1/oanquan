# Online private rooms — implementation status
Draft only; do not enable kOnlineEnabled. Backend currently implements room creation, joining, hashed guest credentials, reconnect, hibernating sockets and expiry. No authoritative game engine or Flutter network integration yet.

Next steps:
1. Port multi_v1 engine and serializer to JS/TS; compare Dart fixtures for 2–4 seats, capture, debt, settlement and loop guard.
2. Persist state, revision and per-seat action IDs atomically; broadcast accepted events and authoritative snapshots.
3. Add Flutter WebSocket repository, secure session storage and online controller independent of offline saves. Disable undo/hints/restart and interstitial ads during active online games.
4. Add lobby ready/start, leave, reconnect, animation catch-up and seat-relative board rendering.
5. Add origin policy, rate limits, unauthenticated socket expiry, abuse controls and integration tests.
6. Deploy only to Workers Free after quota and security checks. No D1 or R2 required for MVP.
7. Enable online flag only after cross-device tests pass.

Local backend: cd backend && npm install && npm test && npm run dev.
Health explicitly reports gameplay:false until engine is integrated.
