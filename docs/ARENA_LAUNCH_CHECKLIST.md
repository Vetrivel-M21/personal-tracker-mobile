# Arena Launch Checklist

Complete every item below before setting `FEATURE_COMPETITION=true` in production.

- [ ] **Attempt verification or review workflow**: End-to-end review queue (`GET /api/admin/attempts/pending`, `PATCH /api/admin/attempts/{id}`) tested with pending, verified, and rejected states.
- [ ] **Camera counter accuracy test**: Benchmarked AI rep counter against manual counts for both push-ups and pull-ups across lighting/camera angles, with test results recorded:
  - Push-ups accuracy result: _TBD_
  - Pull-ups accuracy result: _TBD_
- [ ] **Minimum users per region**: Configured/verified minimum active competitor threshold per region before regional leaderboards are displayed (to avoid sparse/empty or trivially gamed boards).
- [ ] **Moderation / admin tool**: Admin tooling ready to inspect flagged attempts, reject invalid submissions, and ban/mute repeat offenders.
- [ ] **Report / abuse handling**: In-app reporting flow and operational SLA for reviewing reported scores/videos.
- [ ] **Privacy policy & Data safety updates**: Privacy policy and Google Play Data safety form updated to accurately declare camera (on-device pose estimation) and optional location (country/region/city) usage.
- [ ] **Rate limits reviewed**: Attempt submission (`maxAttemptsPerHour`), `/api/config/features`, and `/api/competition/*` rate limits reviewed for production traffic.
