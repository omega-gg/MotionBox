# MonkeyPlus history

## Context
Connected MonkeyPlus users get a "History" section on the account page with three buttons:
"All tracks", "MotionBox tracks" and "MotionMonkey tracks". Each opens, in the Browse panel like
any remote playlist, what the user's MotionBox and/or MotionMonkey installations have been
playing. Each list is capped at 500 tracks and resumes at the last pushed position.

Principles:
- **Write-only aggregate.** Apps only push what they play. The local "Tracks" feed stays local
  and is never synced back. Lists are fetched when opened or reloaded, not in real time.
- **Plain URLs, local intelligence.** Supabase stores only the source URL, with its `#t`, plus
  the key the app computes with `WControllerPlaylist::cleanSource()`.
  - The app resolves titles and covers from the URL like any source.
  - The server only stores, upserts, orders and caps what it is given.
- **No duplicates.** There is one row per user, app and key. The last push wins: its URL (so its
  `#t`) and `played_at = now()`.
- **At most 16 installations** per user. A 17th replaces the one seen least recently.
- Efficient, clean and simple, faithful to Sky and MotionBox.
  - Sky stays generic: the app configures the URLs.
  - Objects are created lazily.

**Source of plays.** The track being played is always moved or inserted at index 0 of the local
"Tracks" feed (`label: "tracks"`, index 0 of the Feeds folder).
- Its position is the `#t=<seconds>` fragment of its source, written on pause, stop, track
  change and close (`Gui.qml` `saveTrackData`).
- That is the existing currentTime monitoring, so no new timer is needed.

## 0. Setup
- Sky and MotionBox: `git checkout bunjee/dev-account`, which is at the same commit as `master`.
- Copy this plan to `MotionBox/doc/monkeyplus-history.md`.

## 1. Supabase (`supabase/migrations/<ts>_history.sql`)
- **`devices`:** `id uuid pk default gen_random_uuid()`, `user_id uuid default auth.uid()
  references auth.users on delete cascade`, `app text`, `name text`, `seen_at timestamptz
  default now()`.
- **`history`:** `user_id uuid default auth.uid()`, `app text`, `key text`, `url text`,
  `played_at timestamptz default now()`, `primary key (user_id, app, key)`, and an index on
  `(user_id, played_at desc)`.
- Both tables have owner-only RLS (`user_id = auth.uid()`).
- **RPCs**, all `security invoker`:
  - `history_device(p_id uuid, p_app text, p_name text) returns uuid`. A known id bumps
    `seen_at`. Otherwise it inserts a new device, after deleting the oldest when the user
    already has 16.
  - `history_push(p_device uuid, p_key text, p_url text)`.
    - The device must exist for the caller, otherwise it raises and the app registers again.
    - It bumps `seen_at`.
    - It upserts the row for the device's `app`, setting `url` and `played_at = now()`.
    - It prunes that user and app to the newest 500 rows.
  - `history_urls(p_app text default null) returns setof text`, `stable` so it can be called
    with GET. It returns the URLs, `distinct on (key)` with the latest `played_at`, across both
    apps when `p_app` is null, newest first, `limit 500`. It is not called `history`, so it
    doesn't share its name with the table.
  - An unknown device raises `errcode = 'PT404'`, which PostgREST turns into HTTP 404, the
    status `WAccountPush` registers again on. `P0002` comes back as a 500.
- Applied to the live project with the Management API
  (`POST /v1/projects/zfwflamgkwyaupbxfnno/database/query`, `SUPABASE_ACCESS_TOKEN` in
  `.env.local`).

## 2. Sky (generic)
- **`WAccount`:**
  - `QNetworkReply * get(url)` and `post(url, json)`, built with the existing `getRequest()`.
  - A token refresh timer at `expires_in - 60 s` (`grant_type=refresh_token`), so pushes keep
    working past one hour.
- **`account:` URLs:**
  - `WBackendNetQuery::TypeAccount` and `WControllerPlaylist::urlIsAccount()`.
  - `applySourceFolder` and `applySourcePlaylist` send them to the loader registered for that
    type, like the `vbml:` branch.
- **New `WLoaderAccount`** (SkGui `io/`, shaped like `WLoaderVbml`). The constructor takes
  `(account, url)`, so it has no properties:
  - `account:<path>` becomes `account->get(url + "/" + path)`.
  - A request error goes to `setError`, and the playlist stays empty.
  - The returned JSON array of URLs becomes the minimal VBML playlist: `title:` taken from the
    URL's `title` item, then `tracks: |` with one URL per line.
  - Sky then creates the tracks and loads their titles and covers lazily, like any playlist of
    sources.
- **New `WAccountPush`** (SkGui `media/`):
  - The constructor takes `(account, playlist, app, urlDevice, urlPush)`, and a `playlist()`
    getter lets the owner `tryDelete()` it, like the feed loaders' `history()`.
  - It ignores events while the playlist `isLoading`: a disk load inserts the tracks again.
  - On a 404 (device replaced) it registers again, then pushes.
  - It registers the device once, keeping its id in `{pathStorage}/device.ini`.
  - When an insert, move or update touches index 0 of a loaded playlist, a 1 s single-shot timer
    pushes track 0's `cleanSource` and source. Updates that follow each other (duration, then
    `#t`) become one push.
- Add the files to the `.pri` lists and add the forwarding headers.

## 3. MotionBox
- **`src/*/*.pri`:** add the new Sky files.
- **`ControllerCore`:**
  - A `CORE_ACCOUNT` constant holds the Supabase base URL, used for auth, the loader and the
    RPCs.
  - Register `WLoaderAccount` (`account`, and `url` = the Supabase `rest/v1/rpc` base).
  - `onConnected()` creates `_push` on the "tracks" feed when the account connects, and
    releases it when it disconnects. `onFeedUpdated` calls it again, in case the feed is
    created after the connection.
  - Configure `app = "motionbox"` and the two RPC URLs.
- **`content/PageAccountUser.qml`:** a `BarSettings` "History" and three `ButtonActionFull`
  buttons calling
  `pBrowse(text, app)`. It builds
  `"account:history_urls?title=" + encodeURIComponent(title)` (plus `&p_app=…`), collapses the
  account panel and calls `panelBrowse.browse(url)`. That is not `gui.browse()`, which starts
  playing the result when something is already playing.
- MotionMonkey wiring comes later, with `app = "motionmonkey"`.

## 4. Docs and commits
- Learnings go in `MotionBox/doc/monkeyplus-history.md`, and the tables and RPCs in the
  supabase `implementation.md`.
- Local commits on `bunjee/dev-account` (Sky, MotionBox) and `3unjee/dev` (supabase). Push only
  on "push".

## Verification
No test suite for now.
- **curl on the RPCs:**
  - device creation, and a 17th device evicting the oldest;
  - the same URL pushed twice with a different `#t`, which leaves one row with the last `#t`;
  - the prune at 500;
  - `history(null | 'motionbox')`.
- **MotionBox:** play two tracks and pause one. Then:
  - "MotionBox tracks" lists both, newest first;
  - the paused one resumes at its time;
  - the local Tracks feed is unchanged.
