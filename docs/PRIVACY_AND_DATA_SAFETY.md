# Privacy Policy & Google Play Data Safety Draft

## 1. Fitness & Awakening Profile Data
When you complete the Awakening Protocol onboarding or update **Settings > Plan**, Aura stores only structured categories you choose:
- **Body metrics (optional):** `height_cm`, `weight_kg`, `sex`, `units`, `date_of_birth` (for age verification `>= 13` and conservative under-18 training rules).
- **Training preferences:** `primary_goal`, `experience`, `training_weekdays`, `session_minutes`, `equipment`, `timezone`.
- **Safety & limitations (optional, consent-gated):** `limitations` (enum categories such as `knee`, `lower_back`, `shoulder`, `wrist_elbow`, `ankle_hip`) and `health_flags` (enum categories). No free-text health notes are collected or stored.
- **Consent record:** `consent_version` and `consent_at` timestamp recorded before any health category is accepted.

## 2. Purpose & Retention
- **Purpose:** Personalize your weekly workout split, exclude movements that conflict with selected limitations, and compute daily trials in your local timezone.
- **Analytics & Logging:** Profile and health values are never logged to server logs and never attached to analytics events.
- **Retention:** Retained while your account is active so your training plan and progress persist.

## 3. Export & Deletion
- **Export:** Download all account and fitness profile data at any time via `GET /api/me/export` (Profile > Export Data).
- **Deletion:** Delete your account permanently via `DELETE /api/me` (Profile > Delete Account), which cascades and deletes your profile, workouts, quests, habits, and XP history.

## 4. Medical Disclaimer
Not medical advice. Consult a professional before starting an exercise program.

