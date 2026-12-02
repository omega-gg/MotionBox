# Backend accounts

## Context
MonkeyPlus was the only account, and it was hard-wired: the Supabase `WAccount`, one
`WLoaderAccount`, and History rows holding MonkeyPlus URIs.

Accounts now live at the backend level:
- **Declaration:** a VBML backend declares an account and its playlists.
- **Playlists:** they use the usual `vbml:run` URIs.
- **Session:** stored locally, obfuscated like MonkeyPlus.
- **Startup:** logins happen in the background.

YouTube comes first, with History, Recommendations and Subscriptions. MonkeyPlus declares its
playlists the same way.

**The login behaviour is VBML.** The YouTube requests and their parsing are backend routines,
so a login change only needs a `youtube.vbml` update, not an app release. Sky runs the routines,
stores the session they return, and schedules the next call. Everything but the pages lives in
Sky, so MotionMonkey gets it with a few lines.

### YouTube sign-in
It is the TV device flow (OAuth 2.0 device grant, RFC 8628). It was checked live on 2026-12-01.

- **Sign-in:** the app shows a code, and the user enters it at `google.com/device`. Google's page
  picks the account. This is a one-time step, because the refresh token renews access silently.
- **Requests:**
  - `POST oauth2.googleapis.com/device/code` with `{client_id, scope}` returns `user_code`,
    `device_code`, `verification_url` and `interval`.
  - Poll `POST .../token` with the device grant until it returns `access_token` and
    `refresh_token`. In between, it answers `authorization_pending` or `slow_down`.
  - A refresh uses `grant_type refresh_token`. Its reply has no new `refresh_token`.
- **Feeds:** `POST youtube.com/youtubei/v1/browse` with `Authorization: Bearer` and the TVHTML5
  client. The WEB client answers 400 with this token. The browse ids are `FEhistory`,
  `FEwhat_to_watch` and `FEsubscriptions`.
- **Tiles:** each item is a `tileRenderer` with `contentId`, `contentType` and
  `tileMetadataRenderer.title.simpleText`.
- **Paging:** the last `nextContinuationData` of a page continues it. It is sent back as
  `{"context":…, "continuation": token}`.
- **Measured:** a page holds about 15 videos. After 6 pages there were 84 History, 63
  Recommendations and 118 Subscriptions videos, all with more left.

## 1. VBML
- **Declaration:** a flat `account:` block, right after `items:`.
  ```yaml
  account:
      url: https://www.youtube.com/account
      feeds: |
          History
          Subscriptions
      playlists: |
          Recommendations
  ```
  - `url` is the backend webpage, used by "forgot my credentials" and "Account page".
  - `feeds` and `playlists` have one title per line. The label is the lowercased title, and the
    URI is `vbml:run?backend=<id>&method=view&label=<label>` for both. The panel lists the feeds
    first, with the feed or playlist icon of the library.
  - Account playlists can't go in the top-level `items`: `hasSearch()` would turn them into
    search items.
- **Login requests:** `CREATE_QUERY` builds the `login`, `poll`, `refresh` and `logout`
  methods. It receives `account`, the session hash.
- **Login replies:** a new `EXTRACT_ACCOUNT` routine reads `data` and returns:
  - `account`, the session;
  - `error`, the text shown to the user;
  - `next`, the next method;
  - `expiry`, when to refresh.

  While the session holds a `code`, the user has to enter it on its `link` page. A backend with
  `EXTRACT_ACCOUNT` has a scripted login.
- **YouTube account name:** after a token, `next "name"` posts to `account/accounts_list` once,
  and the reply stores `name` in the session. A failed name request keeps the session.
- **YouTube** (1.0.136):
  - The TV client id, secret and scope are `SET`s in `CREATE_QUERY`.
  - `view` posts to `youtubei/v1/browse` with the Bearer from `account`. Its `EXTRACT_PLAYLIST`
    branch, `id 6`, keeps the video tiles and chains 5 pages (about 75 videos).
- **MonkeyPlus** (1.0.1):
  - Its block lists the feeds `All`, `MotionBox` and `MotionMonkey`, whose labels are the `q`
    values MotionMonkey already uses.
  - `CREATE_QUERY` copies `label` into `q`. Its login stays in the app (`WAccount`).
- **Index** (1.0.315): `backend_account: monkeyplus youtube`, in display order. Old clients
  ignore it.

## 2. Sky
- **`WBackendNet` and `WBackendUniversal`:**
  - `getAccount()` returns `{url, feeds, playlists, login}`.
  - `extractAccount()` runs `EXTRACT_ACCOUNT`.
  - `applyAccount()` stores the session. `createQuery` and `EXTRACT_ACCOUNT` receive it as
    `account`.
  - `WBackendNetAccount` holds `account`, `error`, `next` and `expiry`.
- **`WBackendIndex`:** `getAccountIds()` comes from `backends_account`.
- **Removing from an account playlist:** a backend opts in by scripting a `remove` method in
  `CREATE_QUERY` (MonkeyPlus does). `WAccountList::canRemove(playlist)` and
  `removeTracks(playlist, indexes)` run it with the playlist label and the keys as a json list in
  'q', and `WLoaderAccount` posts the account queries that have a body.
- **`WAccountBackend`** (SkGui) drives the routines with no protocol knowledge:
  - **A run:** `createQuery(method)`, then `WControllerPlaylist::getDataQuery`, then
    `extractAccount`.
  - **Applying a reply:** it applies and saves the session, follows `next`, and refreshes a
    minute before `expiry`.
  - **QML:** `code`, `link`, `name`, `isConnected`, `isLoading` and `error`, plus
    `login(remember)` and `logout()`.
  - **Expiry and next together:** the refresh timer starts before `next` runs, so the YouTube
    `name` request that follows a token keeps its expiry.
  - **Storage:** the session goes in `account-<id>.ini`, obfuscated with `WCrypter`, and only
    while connected.
  - **Lifetime:** it holds its backend, because the session lives there.
- **`WAccountList`** (SkGui), the list the apps share:
  - `addAccount(id, object)` for an account the app logs in itself.
  - `load(ids)` creates a `WAccountBackend` for each scripted login. It runs after the current
    call, because `backendFromId` processes events.
  - Its `accounts` entries are `{id, title, cover, url, login, playlists: [{title, source, feed}],
    account}`, feeds first.
- **Unchanged:** `WAccount` and `WLoaderAccount`.

## 3. MotionBox
- **`ControllerCore`:**
  - creates `WAccountList`, then calls `addAccount("monkeyplus", _account)`;
  - sets the `accounts` context property, in place of `account`;
  - calls `load(_index->getAccountIds())` in `onIndexLoaded`.
- **`PanelAccount`:**
  - A title bar with a `ButtonSettingsAction` that switches backends, copied from
    `PanelSettingsAction`. Inheriting it doesn't work, because `LoaderSlide` ignores an
    unchanged source.
  - The button and the menu rows show the backend cover untinted (`enableFilter: false`,
    `ContextualPage.ItemCover`).
  - The menu hides when the panel height changes, since it would no longer be aligned.
  - `AreaContextualApplication.pGetPanel` includes the panel, so the menu opens next to it.
- **`PageAccount`:**
  - exposes `current`, `account` and `urlAccount`;
  - scrolls in a `ScrollArea`;
  - loads `PageAccountUser`, `PageAccountDevice` (scripted login) or `PageAccountLogin`.
- **`PageAccountLogin`** loses its "MonkeyPlus" title. While connecting, its fields, "Stay
  connected" and "forgot my credentials" are hidden, the error label moves to the top and reads
  "Connecting...", and Connect becomes "Cancel": `WAccount::logout()` aborts the login in
  flight.
- **`PageAccountDevice`:**
  - "Connect", then the code in a read-only `LineEditCopy` with a "Copy" button;
  - "Open sign-in page", which opens `link`;
  - while connecting or waiting for the code, the button becomes "Cancel" (`logout()`) and
    "Stay connected" is hidden; the top label reads "Connecting..." until the code comes;
  - no "forgot my credentials": with a code sign-in there are none.
- **`PageAccountUser`:** the email, or "Connected", then up to 8 Playlists rows, then the Account
  section.

## 4. MotionMonkey, later
- Add `WAccountBackend` and `WAccountList` to its `.pri` lists.
- Add the same `ControllerCore` lines.
- Mirror the pages in SkyTouch. Its Playlists rows call `panelTracks.show(source)`.
- Its history then uses the `label=` URIs, so `monkeyplus.vbml` can drop the copy of `label`
  into `q` and switch on `label`.

## Learnings
- **No `QUERY_ACCOUNT`:** the login requests are `CREATE_QUERY` methods, which already take a
  method and return a query. Only the replies needed a routine.
- **The UI keys live in the session:** `code` and `link` are in the session hash. Script
  results start empty on every run, so a pending poll would otherwise clear them.
- **`delay` spaces queries per host:** it doesn't wait a fixed time. The first poll goes out
  right away and the next ones are `interval` apart, which suits polling.
- **HTTP errors reach the script:** an error with a body (`authorization_pending`,
  `invalid_grant`) is read by `EXTRACT_ACCOUNT`. Only an error with no body is treated as a
  network failure: the session is kept and the refresh is retried after a minute.
- **Nested `|` blocks:** they parse inside `account:`. The block ends at the first less indented
  line.
- **`data` is taken in QML:** every `Item` already has a `data` property, so the panel's account
  is `current`.
- **Includes:** `WRemoteData` comes from `WControllerDownload`.
- **Don't create backends before the local copy:**
  - A dev build loads the index from storage, then copies the local backends over it.
  - The first version of the list created the YouTube backend from the stale storage file.
    Its version differed from the index, so Sky downloaded `youtube.vbml` from GitHub master
    and overwrote the local copy, and the list came out empty.
  - Dev builds now load the accounts in `onReload`, after the copy. Release builds load them in
    `onIndexLoaded`. Both reload them in `onUpdated`.
- **Sky components are deployed from a list:** `content/generate.sh` copies only the listed
  `SkyComponents`. `LineEditCopy` had to be added, otherwise the page fails with "is not a type"
  and the panel stays blank.
- **Revoke with a POST body:** a `GET .../revoke?token=` answers 404, and the token ended up in
  `log.txt` through the failed URL. The token now goes in the body.
- **TV feeds are shelves:**
  - Subscriptions start with a "Most relevant" shelf, out of date order. Its tiles come before
    its title, so the script keeps what follows the next `shelfRenderer`.
  - Recommendation shelves share videos: the script skips repeated ids on a page, and
    `clearDuplicate` drops the ones a previous page already added.
  - Only TVHTML5 accepts the TV token: ANDROID, IOS, MWEB and WEB answer 400.
  - A video watched in part has `watchEndpoint.startTimeSeconds` (and a
    `percentDurationWatched` overlay). The script appends it as `#t=<seconds>`, the fragment
    `WControllerPlaylist::extractTime` reads. A finished video has none and starts over.
- **Account playlists show their backend:** their title starts with the backend name ("Youtube -
  Subscriptions", "MonkeyPlus - All Tracks") and their cover is the backend cover. A cover set by
  a script is used as is, unlike the `cover:` header which resolves `/cover/...` against the
  origin, so the scripts give the full URL.
- **Pushing the playback to YouTube is blocked for now** (tested 2026-12-02):
  - The history is written by the player's tracking pings: `videostatsPlaybackUrl` and
    `videostatsWatchtimeUrl` with `cpn`, `cmt`, `st` and `et`, as in yt-dlp's `--mark-watched`.
  - Their URLs have to come from a signed-in player request. With the TV token, the TVHTML5
    `player` answers `UNPLAYABLE` "The page needs to be reloaded", even with the TV player
    `signatureTimestamp` and the current client version. It's the same anonymously and with
    yt-dlp's exact TV client (user agent, `X-YouTube-Client-*` headers, visitor id, versions
    7.20260707 and 5.20260707), so the TV player now needs more than plain HTTP, likely an
    attestation token. The web and mobile clients refuse the TV token.
  - The URLs of an anonymous VISIONOS player are accepted (204) with the Bearer, but the history
    doesn't change: they're not tied to the account. yt-dlp only marks watched with browser
    cookies.
  - So the sync is one way: we read the History with its resume points.
- **One spacing for every row:** the `*Action` rows draw their box `st.dp4` inside the panel,
  so two rows sit `st.dp8` apart. Line edits, check boxes and the Copy button use the same `st.dp4`
  inset and `st.dp8` gaps, otherwise they look indented next to the labels and buttons.
- **The list is filled locally:** `backendFromId` processes events, so a second `load()` queued
  at startup (`onIndexLoaded`, then `onReload` or `onUpdated`) could run inside `onLoad`. The
  inner run rebuilt the list and the outer one appended to it, listing every account twice.
  `onLoad` now fills a local list and assigns it at the end.
- **MonkeyPlus is always listed:** an account added by the app comes first, even when the index
  doesn't declare it. When the list is empty, the panel says "No account available".
