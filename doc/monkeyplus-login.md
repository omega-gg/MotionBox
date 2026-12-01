# MonkeyPlus login in MotionBox

## Context
MonkeyPlus subscribers (get.omega.gg, $0.99/month) log in with their registration email and
the password they set on the site. MotionBox gets a user button for that. A connection is
valid only when the account has an active MonkeyPlus subscription. Connecting runs in the
background and never blocks the UI.

The account client goes into Sky so MotionMonkey can reuse it. Sky stays generic: nothing
in it knows about MonkeyPlus, omega.gg or the database tables. MotionBox configures it.

Rules: efficient, clean and minimal code, faithful to Sky and MotionBox. The UI sits behind
`Loader`s so nothing is built before it is needed.

Repositories: `C:\dev\workspace\Sky` and `C:\dev\workspace\MotionBox` (master), plus the
website access endpoint in `C:\dev\workspace\supabase` (see its `implementation.md`).

## 1. Sky: `WAccount` (`src/SkCore/src/network/`)
A `QObject` plus `WPrivatable`, following the `WModelCompletionGoogle` pattern, wrapped in
`#ifndef SK_NO_ACCOUNT`. It is a client for the Supabase Auth API.

- **Configuration:**
  - `url`: the auth API base.
  - `key`: sent as the `apikey` header.
  - `urlCheck`: optional. A GET sent with the bearer token; the connection is valid only
    when the reply is a non-empty JSON array.
- **State** (read only, with NOTIFY signals): `email`, `isConnected`, `isLoading`, and
  `error` as an enum (`ErrorNone`, `ErrorCredentials`, `ErrorAccess`, `ErrorNetwork`). The
  app writes the user-facing text.
- **API:** `load()`, `login(email, password, remember = true)` and `logout()`. The UI's
  "Stay connected" checkbox is `remember`.
- **Flow.** Asynchronous `QNetworkReply` calls on the class's own `QNetworkAccessManager`,
  with JSON parsed by `QJsonDocument`.
  - `login`: `POST {url}/token?grant_type=password` with `{email, password}`.
  - `load`: reads the saved session, then `POST {url}/token?grant_type=refresh_token`.
  - Both continue with the `urlCheck` GET.
  - If the check passes, `email` and the rotated refresh token are saved.
  - A 400 or 401 reply, or a failed check, clears the session. A network error keeps it.
  - `logout` revokes the session on the server (`POST {url}/logout?scope=local`, sent and
    forgotten) and clears it locally. Supabase's default `global` scope would also end the
    user's other sessions, get.omega.gg included. The access token stays valid until it
    expires (about an hour), and an offline logout only clears locally.
  - `getRequest(url)` builds every request: the `apikey` header, plus the bearer token once
    there is one.
- **Storage:** `QSettings` in `{pathStorage}/account.ini`, holding `email` and `token`. This
  follows `WCookieJar`. The password is never stored.
  - The refresh token is obfuscated with `WCrypter` (the `ACCOUNT_KEY` constant). This is
    obfuscation, not encryption: anyone with the Sky source can decode it.
  - `login(email, password, remember = true)`: without `remember`, `save()` clears the file and
    the session only lives in memory until the application closes.
  - An older plain-text token decodes to garbage, the refresh fails, and the user logs in
    again once.
- **SSL:** the class does not use `wControllerDownload`, because `WLoaderNetwork` switches
  off certificate checks. Its own manager keeps Qt's default verification.
- **Files:**
  - `WAccount.h`, `WAccount_p.h` and `WAccount.cpp`.
  - `src/SkCore/src/network/network.pri`.
  - Forwarding headers `include/SkCore/WAccount{,.h}` and
    `include/SkCore/private/WAccount_p{,.h}`.

## 2. MotionBox C++
- `src/network/network.pri`: add the `$$SK_CORE/network/WAccount*` files.
- `src/controllers/ControllerCore.{h,cpp}`:
  - Add a `WAccount * _account` member (`NULL` in the constructor), created in `load()` like
    `DataOnline`, so nothing is allocated before the application loads.
  - In `load()`, set `url` to `https://zfwflamgkwyaupbxfnno.supabase.co/auth/v1`,
    `key` to the anon key (public by design), and `urlCheck` to
    `https://get.omega.gg/api/monkeyplus/access`.
    - That website endpoint applies the same rules as the product page: an admin email
      (`ADMIN_EMAILS`, which only the website knows), or an active subscription, paid or
      comp.
    - It authenticates the bearer token with `supabase.auth.getUser` and reuses
      `getActiveSubscriptionForProduct` as that user, so RLS applies.
    - It returns `[{ product }]` when access is granted and `[]` otherwise. It returns 401
      without a valid token, and 404 for a product without `credentials`.
    - A first version queried `/rest/v1/subscriptions` directly. It was replaced because the
      app cannot see the admin list, and admins should connect for free like on the website.
  - Restore the session with `_account->load()` right after the configuration. `load()` runs
    from `Main.qml`'s `onFadeIn`, so the GUI is already visible, and `WAccount::load()` never
    blocks: it reads `account.ini` and starts an asynchronous request.
  - In `load()`'s QML section, next to `DataOnline`: expose it with
    `setContextProperty("account", _account)`, and register it with
    `qmlRegisterUncreatableType<WAccount>("Sky", 1,0, "Account", …)` so QML can compare
    `account.error` with `Account.ErrorCredentials` and the other values. Only the lazily
    loaded account pages read `account`, so it is always set by the time QML needs it.

## 3. MotionBox UI
The account lives in a settings panel, like Downloads and Subtitles. The first version was
a contextual menu and was replaced because a panel looks cleaner. Everything below the
button sits behind a `Loader`.

- **Icons:**
  - `content/icons.sh`: copy FontAwesome `user.svg`.
  - `content/StyleApplication.qml`: add `icon_user` and `icon16x16_user`.
- **`content/BarWindowApplication.qml`:** a standalone `ButtonPushIcon { id: buttonUser }`
  between `buttonExpand` and the window buttons, copied from `buttonDownloads`.
  - Position: anchored to `buttonIconify.left` with a dp32 margin (`parent.right` with dp16
    on Mac). `buttonExpand` re-anchors to `buttonUser.left` with dp12.
  - `checkable: true` with `checked: panelAccount.isExposed`. Push buttons only draw
    `checked` when they are checkable.
  - On press: `Qt.callLater(panelAccount.toggleExpose)`, with a direct call on Qt 4.
- **`content/PanelAccount.qml`:** a `BasePanelSettings` that copies `PanelDownloads`.
  - `isTop: true`, so it slides from the top, right-aligned.
  - The account page URL (`urlAccount`) lives in `PageAccount`, see below.
  - `sources: [ "PageAccount.qml" ]`, loaded on the first `expose()`.
  - `expose()` collapses the other settings panels; `collapse()` follows the same pattern.
- **`content/Gui.qml`:**
  - Adds `actionAccountExpose` (32) and `actionAccountCollapse` (33) and dispatches them.
  - Declares `PanelAccount { id: panelAccount }`.
  - Collapses it everywhere `panelDownloads` is collapsed: back, `panelAddShow`,
    `collapsePanels` and Escape.
  - `PanelSettings`, `PanelSubtitles`, `PanelOutput` and `PanelDownloads` collapse it in
    their own `expose()`.
- **`content/PageAccount.qml`** (`id: pageAccount`): holds `urlAccount`
  (`https://get.omega.gg/monkeyplus`), which the loaded pages read as `pageAccount.urlAccount`,
  and a `Loader` whose source is bound to `account.isConnected`. The content swaps by itself
  on login and logout, and only the visible page is ever created.
- **`content/PageAccountLogin.qml`:** a `BarTitle` "MonkeyPlus" on top (logged out only; the
  connected page starts with the email label), then:
  - `LineEditLabel` fields "Email" and "Password" (`echoMode: TextInput.Password`), as in
    `PageSettingsProxy`.
  - One row under the password field: a `ButtonCheckLabel` "Stay connected" (checked by
    default) on the left, and the `TextLink` "forgot my credentials" (`dp24` high) on the
    right, top-aligned `dp4` under the password field it refers to. Tried and dropped: each
    on its own line, in either order, and a full-width `ButtonCheckSettings`.
  - A `LabelAction` error, shown only when there is an error, just above Connect. It reads
    "Wrong email or password", "No MonkeyPlus subscription" or "Connection failed".
  - A full-width `ButtonPiano` "Connect" (`borderTop`). Return also triggers it, and it is
    disabled while loading or while a field is empty.
- **`content/PageAccountUser.qml`:** a `LabelAction` with the email, an "Account" section bar
  (`BarSettings`, as in `PageVideo`), then two full-width
  `ButtonActionFull` push buttons, one per line. Tried and dropped: piano buttons (wrong row
  height) and an embedded `ListContextual` (push buttons look better here). The buttons are
  "Account page" (`icon16x16_external`) and "Logout", which has no icon. The panel is
  narrower when connected: `contentWidth` is `dp240` instead of `dp320`.

## Verification
- Build MotionBox. The Sky files must compile through `network.pri`.
- Run MotionBox and check:
  - The icon sits between expand and the window buttons.
  - The panel opens with the form, and the UI stays responsive while connecting.
  - Wrong password: "Wrong email or password".
  - An account without a subscription: "No MonkeyPlus subscription".
  - A subscribed or admin account: the page swaps to the email, "Account page" and
    "Logout".
  - After a restart, it reconnects in the background once the GUI is visible.
  - With "Stay connected" unchecked, a restart shows the login form again.
  - Logout: the form comes back, and the revoked refresh token is refused by Supabase (400).
  - Window dragging still stops at the window buttons.

## Learnings
- **SSL:** `WLoaderNetwork` (behind `wControllerDownload`) sets
  `QSslSocket::VerifyNone` on every request. Anything that carries credentials needs its own
  `QNetworkAccessManager`.
- **Time filters:** PostgREST passes filter values to Postgres as text, so
  `current_period_end=gt.now` is evaluated against the server clock. This was used by the
  first, direct version of the access check, and still helps for any static REST query.
- **QML deployment:** the app runs the QML copied into `bin/` by
  `content/generate.sh win64`. New `content/*.qml` files only show up after that step, and
  icons need `generate.sh win64 all`. A new Sky component also has to be added to the
  `generate.sh` file list.
- **Row heights:** full-width rows on a settings page use the `*Action` family
  (`LabelAction`, `ButtonAction`, `ButtonActionFull`): `dp32` plus `dp4` margins. A piano
  button (`dp32` plus the border) next to them looks off.
- **Locked executable:** the link fails with "Permission denied" while MotionBox is running.
  Close the app before rebuilding.
- **`MotionBox.pro`:** every `content/*.qml` file is listed in `OTHER_FILES`. The list only
  feeds the Qt Creator project tree, not the build, so a missing file goes unnoticed: add
  new pages there by hand.
- **New Sky C++ classes** have to be added to Sky's `.pri` and also to MotionBox's
  `src/<module>/<module>.pri`, because MotionBox compiles Sky sources directly. They also
  need forwarding headers in `Sky/include/SkCore/`.
