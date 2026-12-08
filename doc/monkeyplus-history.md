# MonkeyPlus history

## Context
Connected MonkeyPlus users get a "History" section on the account page with three buttons:
"All tracks", "MotionBox tracks" and "MotionMonkey tracks". Each opens, in the Browse panel like
any remote playlist, what the user's MotionBox and/or MotionMonkey installations have been
playing. Each list is capped at 500 tracks and resumes at the last pushed position.

Principles:
- **Write-only aggregate.** Apps only push what they play. The local "Tracks" feed stays local
  and is never synced back. Lists are fetched when opened or reloaded, not in real time.
- **Source, title and cover, local intelligence.** Supabase stores the source URL with its `#t`,
  its title and cover, plus the key the app computes with `WControllerPlaylist::cleanSource()`.
  - A list shows the titles and covers before its sources load. A local track keeps its title,
    so "More like that" can find it online.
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
- Both tables have owner-only RLS (`user_id = auth.uid()`). Since MotionBox is open source, the
  limits are enforced in the database (`20261208010000_history_limits.sql`): sizes, known apps,
  and writes only through `history_device` and `history_push` (`security definer`), so the caps
  can't be bypassed. See the supabase `implementation.md`.
- **RPCs**, all `security invoker`:
  - `history_device(p_id uuid, p_app text, p_name text) returns uuid`. A known id bumps
    `seen_at`. Otherwise it inserts a new device, after deleting the oldest when the user
    already has 16.
  - `history_push(p_device uuid, p_key text, p_url text, p_title text, p_cover text)`.
    - The device must exist for the caller, otherwise it raises and the app registers again.
    - It bumps `seen_at`.
    - It upserts the row for the device's `app`, setting `url`, `title`, `cover` and
      `played_at = now()`.
    - It prunes that user and app to the newest 500 rows.
  - `history_tracks(p_app text default null) returns table (url text, title text, cover
    text)`, `stable` so it can be called with GET. It returns `[{ "url", "title", "cover" }]`,
    which the backend script reads with `JSON_EXTRACT`, like `tmdb.vbml`. The tracks come
    `distinct on (key)` with the latest `played_at`, across both apps when `p_app` is null,
    newest first, `limit 500`. It is not called `history`, so it doesn't share its name with
    the table.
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
- **`WBackendNetQuery::TypeAccount`:** a backend script that sets `SET type "account"` gets
  that query type (`WBackendUniversal::getTypeQuery`).
- **New `WLoaderAccount`** (SkGui `io/`, shaped like `WLoaderVbml`, constructor
  `(account)`): pure transport. It fetches the query URL with `WAccount::get()` (the `apikey`
  and bearer headers) and returns the bytes. A request error goes to `setError`.
- A first version used a custom `account:history_urls?title=…` scheme. `WLoaderAccount` built
  the VBML in C++, and `WControllerPlaylist` had its own `account:` branches. It was replaced by
  a backend so the history uses the same `vbml:run` path as `tmdb`, and it needs less Sky code.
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
  - A `CORE_ACCOUNT` constant holds the Supabase base URL, used for auth and the push RPCs.
  - Register `WLoaderAccount(_account)` for `TypeAccount`.
  - `onConnected()` creates `_push` on the "tracks" feed when the account connects, and
    releases it when it disconnects. `onFeedUpdated` calls it again, in case the feed is
    created after the connection.
  - Configure `app = "motionbox"` and the two RPC URLs.
- **`content/PageAccountUser.qml`:** a `BarSettings` "History", a full-width `ButtonPush`
  "Show Tracks" for all tracks (`pBrowse("all")`), then `ButtonPushLeft` "MotionBox" and
  `ButtonPushRight` "MotionMonkey" sharing the width half and half
  (`pBrowse("motionbox" | "motionmonkey")`). `pBrowse` collapses the account
  panel and calls `panelBrowse.browse("vbml:run?backend=monkeyplus&method=view&q=" + app)`.
  That is not `gui.browse()`, which starts playing the result when something is already
  playing.

## 3b. Backend (`C:/dev/workspace/backend`)
- **`monkeyplus.vbml`** (title "Monkey+", id `monkeyplus`):
  - `CREATE_QUERY` turns `method=view` and `q` into
    `…/rest/v1/rpc/history_tracks[?p_app=…]` with `SET type "account"`. The title goes in
    `queryData`.
  - `EXTRACT_PLAYLIST` sets the title and appends one track per row, with its `url`, `title`
    and `cover`.
- **`index.vbml` / `indexLite.vbml`:** registered in `backends:` only, not in the
  `backend_track` / `backend_search` lists, so it is routable but stays out of the Backends
  panel, like `opensubtitles`. Index version bumped.
- **Ids:** `monkeyplus` stays the id everywhere (URLs, backend, slug, database). "Monkey+" is
  only a display title: a `+` in a query string is often read as a space.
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

## History list loading speed
- Every track of a history list loads its source. The pushed title and cover show first. For
  YouTube, `youtube.vbml` `QUERY_TRACK` sets `delay`, which spaces the queries per host
  (`WControllerDownload::checkDelay`). At 1000 ms a list filled in at about one track per
  second, so it went down to 200 ms (backend `youtube.vbml` 1.0.135), about five per second.
- `WBackendNetQuery::maxHost` (3 by default, `WBackendNet.cpp`) was not the bottleneck: the
  delay paces the requests before the concurrency limit is reached.
- If 429 "Too Many Requests" come back, raise the delay again. The other option is a local
  lookup: the history fills title, cover and duration for the URLs already in the local Tracks
  feed (`indexFromSource(url, true)`).

## Progress bar on loaded tracks
- `ComponentTrack` draws the `#t` progress from the track duration. It used to update only on a
  source change, so tracks that arrive as bare URLs (history lists) never showed it: their
  duration comes later, when the track loads. It now also updates on `loadState`
  (`pState`), which covers any playlist of plain URLs.

## Removing tracks
- One RPC removes tracks: `history_remove(p_keys, p_app = null)`, for an app or for every app
  (supabase migration `20261201000000_history_remove.sql`).
- Removing tracks from the local Tracks feed removes them from the MonkeyPlus history of the app.
  `WAccountPush` is a `WPlaylistWatcher`: `beginTracksRemove` reads the `cleanSource()` keys while
  the tracks still exist, and the tracks removed in a row go in a single post with its app.
- The MonkeyPlus feeds opened in the browse panel (All, MotionBox, MotionMonkey) offer
  "Remove Track", "Remove N Tracks" for a selection, and the Delete key. It's generic: Sky's
  `WAccountList::canRemove(playlist)` is true when the backend of an account playlist scripts a
  `remove` method, and `ListPlaylist.pRemove` calls `WAccountList::removeTracks`. That runs
  `createQuery("remove", label, keys)`, with the keys as a json list in 'q', through the account
  loader, which posts the queries that have a body. `monkeyplus.vbml` posts them to
  `history_remove` with the label as the app, or no app for 'all'.
- The feed drops its last track before an insert when it's full (`addHistoryTrack`). That removal
  is not sent: `history_push` already trims the server beyond 500 per app. Mirroring it was a
  redundant request on every play, and wrong with several devices of one app, since the oldest
  local track may have been played recently on another device.
- Clearing the feed is not mirrored: a playlist also clears itself internally, which must not wipe
  the server history.
