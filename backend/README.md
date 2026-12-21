# SYNCRO backend

SYNCRO currently uses the existing Supabase project configured in `scripts/auth_screen.gd`. Its social and cloud-save tables use the `syncro_` prefix so they remain separate from unrelated application data in the shared project.

## Installed schema

- `syncro_profiles`: username and public display name; authenticated users can search profiles.
- `syncro_friend_requests`: pending, accepted, and declined requests, readable only by the two participants.
- `syncro_world_saves`: private per-user JSON world saves.
- Row Level Security is enabled on all three tables.
- A database trigger creates a SYNCRO profile when a new Supabase Auth user is created.

## Client integration

The Godot autoload `SyncroBackend` sends authenticated requests using the current user's access token:
- Search a profile by exact username.
- Send a friend request and accept or decline received requests.
- Save and load the current Farm Life state.

The Android client contains only the Supabase project URL and publishable key. Never place a service-role or secret key in the game client.

## Current limits

Cloud Save currently stores the starter Farm Life state only. The friend interface is request-based; a full friends list, remove/block controls, notifications, and online presence are not implemented. Validate the flows using two separate accounts and physical Android devices before public release.
