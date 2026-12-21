# SYNCRO free backend setup

SYNCRO's planned social and cloud-save backend uses Supabase Free. GitHub Actions builds are used for Android releases; no paid game server is required for the initial account, friend-request, and cloud-save APIs.

## Required project

Create a **dedicated Supabase project for SYNCRO** on the Free plan. Do not apply the migration to an unrelated project. Keep the project URL and publishable key in the app's public configuration; never place a service-role or secret key in the Android app.

## Database migration

Apply the SQL in `supabase/migrations/202612210001_syncro_social_and_worlds.sql` to the dedicated project.

It creates:
- `syncro_profiles`: searchable usernames and public display names.
- `syncro_friend_requests`: pending, accepted, and declined friend requests.
- `syncro_world_saves`: private per-user world JSON saves.

Every table has Row Level Security enabled. Profile updates and world saves are restricted to their owner. Friend requests can be read only by the sender or receiver; only the receiver can accept or decline a pending request.

## Not yet connected

The current Android client still needs the dedicated project's URL and publishable key before friend search, requests, and cloud saves can be enabled. Existing authentication currently points to a different Supabase project, so this migration must not be applied there without confirming it is the SYNCRO backend.
