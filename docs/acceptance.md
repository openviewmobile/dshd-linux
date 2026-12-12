# Linux Desktop Acceptance Record (2026-11-10)

> Environment: x64 deb `deepseek-harness-0.2.2-rc.1`, Debian bookworm container + Xvfb 1440×900,
> Electron 44.7.0 / Node 24.21.0. The provider is a real OpenAI-compatible gateway on the LAN
> (`newapi-gateway` / `deepseek-v4.1-flash`); the API key is supplied by the local
> `~/.dsh/.credentials.yaml` and is never written into the repository.
>
> CJK fonts were installed in the container specifically for acceptance; this is a test-environment
> difference, not an application dependency. In the container, Electron requires
> `--no-sandbox --disable-gpu --disable-dev-shm-usage`.

## 1. Conversation with a Real Provider

| Item | Result |
|---|---|
| Provider | Custom OpenAI Chat Completions (Settings → Models → Custom model API) |
| Model | `deepseek-v4.1-flash` |
| Prompt | “Reply with only one line: DSHD-LINUX-PROVIDER-OK, then write out the result of 17*23.” ([exact original](../evidence/provider-prompt.txt)) |
| Response | `DSHD-LINUX-PROVIDER-OK 391` |
| Latency / usage | 2 s; 9.8K tok; 131 tok/s |
| Evidence | [linux-provider-e2e.png](../evidence/linux-provider-e2e.png), [provider-e2e.json](../evidence/provider-e2e.json) |

This call went through the full chain: Electron → bundled Node → dsh Host → custom provider → LAN
gateway → streamed model response → Web UI rendering. It is not a mock, and it does not merely test
`/v1/models`.

## 2. Office → PDF (historical rc.1 evidence)

> Historical note: the `v0.2.2-rc.1` build shipped the WASM payload. The
> `v0.2.2-rc.1.5` AppImage does not contain `soffice.wasm`; do not treat the
> rc.1 results below as proof that the current binary is self-contained.


The Linux package already bundles `@deepseek-ai/libreoffice-kit-wasm@0.1.5`. `selectOfficeEngine()`
selects `wasm` on Linux, so system LibreOffice is not required, nor does it depend on the upstream
`libreoffice-kit-linux-*` native packages that are missing.

| Format | Output | Time | File header | SHA-256 (first 16 chars) |
|---|---|---|---|---|
| DOCX | 12,461 B | 5 s | `%PDF-` | `81fe3f11de01dd2d` |
| XLSX | 11,633 B | 4 s | `%PDF-` | `b7283d17040e23bd` |
| PPTX | 11,479 B | 6 s | `%PDF-` | `1b01df0650fd42c3` |

Full hashes, missing fonts, and commands are in [office-wasm.txt](../evidence/office-wasm.txt).

### 2.1 In-session Skill Invocation

In a real session, the agent was asked to use `office-export-pdf`:

1. The skill reports the absolute paths of the packaged Node and `libreoffice-kit/lib/cli.js`;
2. The CLI reports `{"runtime":{"backend":"wasm"},...}` and completes the conversion;
3. It produces `/root/dshd-office-acceptance.pdf`, 12,099 B, with a `%PDF-` header;
4. Screenshot: [linux-pdf-export.png](../evidence/linux-pdf-export.png).

### 2.2 In-UI PDF Preview

After showing a PDF with `present`, clicking the file card opens a preview tab on the right:

- The tab path and zoom (67%) and single-page rendering are normal;
- The text layer is readable (`DSHD Linux Office PDF acceptance 391`);
- Screenshot: [linux-pdf-preview.png](../evidence/linux-pdf-preview.png).

The same PDF can also be opened from the **Files** panel on the right, forming a separate
"file browser → PDF preview" path; see
[linux-pdf-preview-files.png](../evidence/linux-pdf-preview-files.png).

Conclusion: the entire PDF chain — "generate → present in session → file browser/session card → UI
preview" — works.

### 2.3 Legacy Binary Office Formats (Format by Format)

Using Apache POI test fixtures (commit `cdcdcf18`, real OLE2 files that `file` identifies as
Composite Document), each format was converted in turn on the same
`@deepseek-ai/libreoffice-kit` WASM backend as the packaged deb; `convert` returned `backend=wasm`
and `missingFonts=[]`, and `render` was then used to render and check the content page by page.

| Format | Input | Output | Pages | Evidence |
|---|---|---|---|---|
| DOC | `SampleDoc.doc`, 27 KB | `SampleDoc.pdf`, 21 KB | 2 | [PDF](../evidence/legacy-office/SampleDoc.pdf), [page 1](../evidence/legacy-office/SampleDoc-page1.png) |
| XLS | `1900DateWindowing.xls`, 6 KB | `1900DateWindowing.pdf`, 9.9 KB | 1 | [PDF](../evidence/legacy-office/1900DateWindowing.pdf), [page 1](../evidence/legacy-office/1900DateWindowing-page1.png) |
| PPT | `SampleShow.ppt`, 123 KB | `SampleShow.pdf`, 28 KB | 2 | [PDF](../evidence/legacy-office/SampleShow.pdf), [page 1](../evidence/legacy-office/SampleShow-page1.png) |

The rendered pages respectively show “I am a test document / This is page 1”, the date “01/01/2000”,
and the titles “Title of the first slide / Subtitle of the first slide”. Fixture sources, SHA-256
values, commands, and the per-page manifest are in
[legacy-office/README.txt](../evidence/legacy-office/README.txt).


## 3. Screen-by-Screen Acceptance

| # | UI / Feature | Result | Evidence |
|---|---|---|---|
| 1 | Welcome screen (Sign in / Add API Key) | Passed | [linux-ui-01-welcome.png](../evidence/linux-ui-01-welcome.png) |
| 2 | Add API Key on first launch | Passed; known UX gap: no Base URL | [linux-ui-02-provider.png](../evidence/linux-ui-02-provider.png) |
| 3 | Empty home page / select workspace | Passed | [linux-ui-03-home.png](../evidence/linux-ui-03-home.png) |
| 4 | Workspace directory picker | Passed | [linux-ui-workspace-picker.png](../evidence/linux-ui-workspace-picker.png) |
| 5 | New session / model selector | Passed | §1 of this document |
| 6 | Real conversation + tool calls + usage | Passed | [linux-provider-e2e.png](../evidence/linux-provider-e2e.png) |
| 7 | PDF export (DOCX) | Passed | [linux-pdf-export.png](../evidence/linux-pdf-export.png) |
| 7a | PDF export (PPTX, UI + preview) | Passed, 11,479 B, `%PDF-` | [linux-pdf-pptx-preview.png](../evidence/linux-pdf-pptx-preview.png) |
| 7b | PDF export (XLSX, UI + preview) | Passed, 11,633 B, `%PDF-` | [linux-pdf-xlsx-preview.png](../evidence/linux-pdf-xlsx-preview.png) |
| 8 | PDF preview tab | Passed | [linux-pdf-preview.png](../evidence/linux-pdf-preview.png) |
| 8b | Files panel → PDF preview | Passed | [linux-pdf-preview-files.png](../evidence/linux-pdf-preview-files.png) |
| 8c | Workspace files panel | Passed | [linux-ui-workspace-files.png](../evidence/linux-ui-workspace-files.png) |
| 9 | Plugins page (built-in settings + experimental plugins) | Passed | [linux-ui-plugins.png](../evidence/linux-ui-plugins.png) |
| 10 | Third-party plugin install (`dsh-plugin-whale-pet@0.2.9`) | Passed | [linux-ui-plugin-enabled.png](../evidence/linux-ui-plugin-enabled.png) |
| 11 | Third-party plugin details / version / update check | Passed | [linux-ui-plugin-detail.png](../evidence/linux-ui-plugin-detail.png) |
| 12 | Third-party plugin uninstall confirmation | Passed | [linux-ui-plugin-uninstall-confirm.png](../evidence/linux-ui-plugin-uninstall-confirm.png) |
| 13 | Desktop pet after enabling the plugin | Passed (small whale on the right) | [linux-ui-plugin-enabled.png](../evidence/linux-ui-plugin-enabled.png) |
| 14 | Full plugin install/enable/uninstall loop | Passed (2026-11-08 baseline) | [linux-ui-06…11](../evidence/) |
| 15 | Settings General | Passed | [linux-ui-settings-general.png](../evidence/linux-ui-settings-general.png) |
| 16 | Settings Models | Passed | [linux-ui-settings-models.png](../evidence/linux-ui-settings-models.png) |
| 17 | Add third-party model provider (catalog) | Passed | [linux-ui-settings-add-provider.png](../evidence/linux-ui-settings-add-provider.png) |
| 18 | Custom model API form | Passed | [linux-ui-settings-custom-provider.png](../evidence/linux-ui-settings-custom-provider.png) |
| 19 | Settings Built-in plugins (component list) | Passed | [linux-ui-settings-builtin-plugins.png](../evidence/linux-ui-settings-builtin-plugins.png) |
| 20 | Settings Agent presets (Standard/PTC/Minimal/Creator) | Passed | [linux-ui-settings-agent-presets.png](../evidence/linux-ui-settings-agent-presets.png) |
| 21 | Keyboard shortcut editor | Passed | [linux-ui-settings-shortcuts.png](../evidence/linux-ui-settings-shortcuts.png) |
| 22 | Automation tasks list / create | Passed (can create from an empty list) | [linux-ui-automation.png](../evidence/linux-ui-automation.png) |
| 23 | Account menu (Settings / Feedback / Sign in) | Passed | [linux-ui-more-menu.png](../evidence/linux-ui-more-menu.png) |
| 24 | Composer menu (permissions / model / export) | Passed | [linux-ui-composer-menu.png](../evidence/linux-ui-composer-menu.png) |
| 25 | Session log export (ZIP) | UI present; not accepted by unpacking every file | Same as above |
| 26 | Multiple tabs / split view / right sidebar | UI present; combined paths not accepted | — |
| 27 | Error recovery page (renderer crash) | Renders; abnormal path | Encountered this time, see §5 |

> Note: screenshots for items 15–21 come from the same session; some overlays (shortcuts) require
> pressing Esc first to close the parent panel, which is a test operation-order issue, not a product
> defect.

## 4. Plugin Compatibility

- Built-in plugins: the Settings pages for Subagent, Web search/fetch, Agent loop, Shell, etc. all
  open; the component list scrolls fully.
- Experimental plugins: Voice input, Custom plugin indexes, Auto authorization review, Change
  requests & worktrees are all visible and can be toggled.
- Third-party plugins: `dsh-plugin-whale-pet@0.2.9` installs successfully from the npm mirror; once
  enabled, the frontend injects the desktop pet, and the details page can read the version, running
  state, source, and license information.
- Plugins run inside the Host process with the same permissions as the main program; installing,
  enabling, and uninstalling do not require restarting the application.

## 4.1 Flatpak 25.08 Install/Start

- bundle: `deepseek-harness-0.2.2-rc.1-linux-x86_64-unsigned.flatpak`, 240 MiB;
- `flatpak install --user --bundle` succeeds;
- ref: `app/com.deepseek.harness/x86_64/master`;
- runtime/sdk/base: `25.08` / `25.08` / `Electron2.BaseApp 25.08`;
- metadata `command=/app/lib/com.deepseek.harness/dsh-launch`;
- Really launched under Xvfb, welcome page renders normally;
- arm64: `app/com.deepseek.harness/aarch64/master`, runtime/sdk/base likewise 25.08, metadata
  `command=/app/lib/com.deepseek.harness/dsh-launch`, welcome page launched under Xvfb;
- Evidence: [flatpak-2508-verify.txt](../evidence/flatpak-2508-verify.txt),
  [flatpak-2508-arm64-verify.txt](../evidence/flatpak-2508-arm64-verify.txt),
  [linux-flatpak-2508-start.png](../evidence/linux-flatpak-2508-start.png),
  [linux-flatpak-2508-arm64-start.png](../evidence/linux-flatpak-2508-arm64-start.png).

## 4.2 Arch / AUR Install and Start

- Package: `deepseek-harness-bin-0.2.2_rc.1-1-x86_64.pkg.tar.zst` (339 MB);
- `pacman -Udd` installation succeeds, and `pacman -Q deepseek-harness-bin` returns `0.2.2_rc.1-1`;
- After installing the dependencies `nss gtk3 pango cairo alsa-lib mesa libxkbcommon libcups libxss
  at-spi2-core libxtst libsecret xdg-utils libx11 libxcomposite libxdamage libxrandr expat zlib
  libnotify xorg-server-xvfb`, it starts successfully under Xvfb and CDP returns the `dsh-app://`
  page;
- Evidence: [linux-arch-aur-start.png](../evidence/linux-arch-aur-start.png),
  [aur-build.txt](../evidence/aur-build.txt).


## 4.3 Release Signing

- Release key fingerprint `0E6023DF4DB8C68AA2202EF876CE5675AFF067FF`, public key at
  [keys/deepseek-harness-release-signing.asc](../keys/deepseek-harness-release-signing.asc);
- All 11 artifacts plus the 5 `SHA256SUMS` files have detached `.asc` signatures, and all 16
  signatures pass `gpg --verify`;
- Record: [release-signing.txt](../evidence/release-signing.txt);
- For the verification method, private key management, and rotation, see
  [release-signing.md](release-signing.md).

## 5. Known Issues (Added by This Acceptance Round)

| Priority | Issue | Description |
|---|---|---|
| P1 | Renderer crash in the container | After the first restart, `Desktop renderer exited: crashed` appeared; stable after adding `--disable-dev-shm-usage`. This has been written into the acceptance script recommendations, but whether ordinary desktops are affected awaits confirmation on real hardware. |
| P1 | Flatpak GUI inside Docker requires a test-only bwrap wrapper | Not needed on a real host; must be re-verified on real Ubuntu/Fedora machines before release. |
| P2 | Add API Key on first launch has no Base URL | Non-technical users must skip it and then configure a custom provider under Settings→Models. |
| P2 | Chinese fonts | The container has no CJK fonts by default, so screenshots show boxes; real desktops usually ship them. The application should not depend on test-container fonts. |
| P2 | Legacy DOC/XLS/PPT | The WASM capability table claims support, but only DOCX/XLSX/PPTX were actually tested. |
| P2 | Flatpak runtime | Both x64 and arm64 have been switched to 25.08 and installation/startup is complete. |

## 6. Reproduction Commands

The real-provider E2E is scripted; use a home directory **with no conversation history** to avoid
false positives from old replies:

```bash
mkdir -p /tmp/dshd-provider-home
cp -a /tmp/dshd-e2e/home/profiles /tmp/dshd-e2e/home/.credentials.yaml \
      /tmp/dshd-e2e/home/.anonymous-user-id /tmp/dshd-provider-home/
chmod 600 /tmp/dshd-provider-home/.credentials.yaml

scripts/e2e-provider.sh dist/linux-x64/*.deb
# -> {"ok":true,"elapsedSeconds":2,"model":"Select model, current deepseek-v4.1-flash",...}
```

The script installs the deb, starts Xvfb/Electron, automatically selects the `$HOME` workspace,
sends the prompt, polls until `DSHD-LINUX-PROVIDER-OK 391` appears, and then takes a screenshot. By
default it uses the image `dshd-linux-test:amd64-e2e` (base image + deb runtime dependencies), which
can be overridden with `IMAGE=`.

Manual inspection:

```bash
docker exec dshd-e2e node /work/scripts/cdp.mjs list
docker exec dshd-e2e node /work/scripts/cdp.mjs eval 'dsh-app' 'document.body.innerText'
docker exec dshd-e2e bash -lc 'DISPLAY=:99 import -window root /work/evidence/x.png'
```

The provider configuration file lives at `/root/.dsh/profiles/desktop/cordis.patch.yml` (or `web`);
`apiKeyEnv` points to an environment variable or `~/.dsh/.credentials.yaml`; do not commit keys to
the repository.

## arm64 container validation (2026-12-04)

Docker Desktop on macOS arm64 (`linux/arm64`) was used with images pulled
through `docker.m.daocloud.io`:

- Debian 12 arm64: `deepseek-harness-0.2.2~rc.1.9` installed from the released
  arm64 `.deb`; `dpkg -s` reports `Architecture: arm64`.
- Fedora 41 arm64: the released `deepseek-harness-0.2.2~rc.1.9-1.aarch64.rpm`
  installed; `/usr/bin/deepseek-harness`, the desktop entry and the 256px icon
  are present.
- Debian 12 arm64 + Xvfb: the released arm64 AppImage was extracted and ran for
  the 30-second timeout without crashing; it required `libasound2`,
  `libgtk-3-0`, `libnss3`, `libgbm1`, `libxss1`, `libxtst6` and `zlib1g-dev`.
  Without `zlib1g-dev` it exits early with `libz.so: cannot open shared object file`.

The arm64 Flatpak bundle and `org.freedesktop.Platform/aarch64/25.08` were
installed in the container. `flatpak list` shows `com.deepseek.harness`
`master`. With `--privileged` (needed for bubblewrap to create its network
namespace), `flatpak run` reaches the app and prints the local `dsh web` URL;
the earlier `bwrap: loopback: Failed RTM_NEWADDR` failure is avoided.

## arm64 session functional test (2026-12-05)

Docker Desktop `linux/arm64`, Debian 12 arm64, AppImage rc.1.9:

- Loaded the existing DSHD profile and opened the session list.
- Created a new session (`ARM64 session test greeting`).
- Sent `hello arm64 session test`; the model replied `Arch: aarch64`,
  `OS: Linux`.
- Approved the one-shot workspace-write command prompt.
- Restarted the app and confirmed the session and message remained.

Evidence: [arm64-session-new.png](../evidence/arm64-session-new.png),
[arm64-session-response.png](../evidence/arm64-session-response.png),
[arm64-session-restart.png](../evidence/arm64-session-restart.png).

The initial arm64 load exposed an environment issue: the copied workspace path
`/home/janeway/Documents/deepseek-harness/default-workspace` did not exist, so
the first turn failed with `working-directory: directory does not exist`. After
creating that directory, the session completed. This is test-environment data,
not a product failure.

## arm64 package-format session checks (2026-12-05)

- Debian 12 arm64 `.deb`: installed, launched under Xvfb, loaded the existing
  profile, created `Deb arm64 session test`, and received a model response.
- Fedora 41 arm64 `.rpm`: installed, launched under Xvfb, loaded the existing
  profile, created `RPM ARM64 session test`, and received a model response.
- AppImage rc.1.9 arm64: same session test passed (new, message, restart).
- Flatpak arm64: bundle and runtime installed; `flatpak run` reached `dsh web`,
  but a session-level Flatpak screenshot was not captured.

The `.deb` initially failed to start with `libasound.so.2` missing because
`libasound2` was not in electron-builder’s default Debian dependency list.
`patches/0002-linux-deb-rpm-flatpak.patch` now declares the full runtime
dependency set, including `libasound2`, `libgbm1` and the GTK/X11 libraries.
A new package build is required for the released artifact to include it. The
AppImage similarly requires the host `libasound2`/`zlib1g-dev` libraries.

Evidence: [arm64-deb-session.png](../evidence/arm64-deb-session.png),
[arm64-rpm-session.png](../evidence/arm64-rpm-session.png).

## arm64 Flatpak session test (2026-12-05)

With a privileged Docker container (bubblewrap needs CAP_NET_ADMIN), the
`com.deepseek.harness` Flatpak installed from the rc.1.9 bundle, using
`org.freedesktop.Platform/aarch64/25.08`, launched under Xvfb. A new
`Simple OK Request` session was created, `Say OK` was sent, and the model
replied `OK`. After stopping and restarting the Flatpak process, the session was
still present.

Evidence: [arm64-flatpak-session.png](../evidence/arm64-flatpak-session.png),
[arm64-flatpak-restart.png](../evidence/arm64-flatpak-restart.png).

## arm64 Flatpak session test (2026-12-05)

The Flatpak was run in a privileged arm64 container (bubblewrap needs network
namespace capability). It loaded the profile, created `Simple OK Request`, sent
`Say OK`, received `OK`, and after restarting the Flatpak process the session
was still present.

Evidence: [arm64-flatpak-session.png](../evidence/arm64-flatpak-session.png),
[arm64-flatpak-restart.png](../evidence/arm64-flatpak-restart.png).

## Debian dependency fix verification (2026-12-05)

The rebuilt rc.1.9 arm64 `.deb` control file now starts its dependency list with:

```text
libasound2, libgtk-3-0, libnotify4, libnss3, libxss1, libxtst6,
xdg-utils, libatspi2.0-0, libuuid1, libsecret-1-0
```

The previous release omitted `libasound2`; the new package includes it.

## arm64 AppImage differential install (2026-12-06)

The earlier install failure was an `ENOENT` from
`AppImageUpdater.doInstall`: `APPIMAGE` pointed at `/tmp/rc18-arm.AppImage`
but that file had not been copied into the privileged container. After copying
the rc.1.8 file there:

- `Application → Check for Updates` found rc.1.9.
- The updater computed a differential download: full 357,624.8 KB, download
  99,841.42 KB (28%).
- Clicking `Install and Restart` replaced the AppImage; the new file is
  366,207,799 bytes.
- A fresh extraction reports `@deepseek-ai/dsh-desktop 0.2.2-rc.1.9`.

The sidebar badge in the test window still showed rc.1.8 after restart, but the
extracted app.asar is rc.1.9; the stale badge is a UI/cache cosmetic issue.
Evidence: [arm64-differential-ready.png](../evidence/arm64-differential-ready.png),
[arm64-differential-installed.png](../evidence/arm64-differential-installed.png).

## Nix build (2026-12-06)

`nix build .#default --option sandbox false` succeeded for
`aarch64-linux` in the `nixos/nix` container. Output:

```text
/nix/store/p96q232w4z2ix2w5j7vxs5j09ziyr1bk-deepseek-harness-0.2.2-rc.1.9
```

The rc.1.9 hashes and the 512px icon path were updated in
`packaging/nix/package.nix`.

## Ubuntu 24.04 arm64 deb test (2026-12-06)

Ubuntu 24.04 arm64 installed the rc.1.9 `.deb`; the first launch failed with
`undefined symbol: snd_device_name_get_hint, version ALSA_0.9` because Ubuntu
24.04 uses `libasound2t64`, not `libasound2`. Installing `libasound2t64`
resolved it; the app then launched and loaded the existing sessions. The Debian
dependency fix should therefore emit `libasound2t64 | libasound2` rather than
only `libasound2`.

## Snapcraft 8 arm64 pack (2026-12-06)

The snapcraft 8.14.5 snap was extracted into an Ubuntu 24.04 arm64 Docker
container with `core24`; `snap` from snapd was installed to satisfy the pack
step. `snapcraft pack` produced:

```text
deepseek-harness_0.2.2-rc.1.9_arm64.snap  300068864 bytes
```

The test used an arm64 temporary variant of the recipe (arm64 AppImage source,
`zlib1g-dev`, 512px icon) and omitted the GNOME extension because the GNOME
extension snaps are not available in the Docker image. Installing the snap
itself was not possible because snapd cannot run in this container.

## Rebuilt rc.1.9 Debian dependency (2026-12-08)

The rebuilt arm64 `.deb` (SHA-256
`579fe05554e1de285ed6354db8090bd60486687b8d321756adc87177bd882734`) has:

```text
Depends: libasound2t64 | libasound2, libgtk-3-0, libnotify4, libnss3,
         libxss1, libxtst6, xdg-utils, libatspi2.0-0, libuuid1,
         libsecret-1-0
```

This covers both Debian 12 (`libasound2`) and Ubuntu 24.04
(`libasound2t64`).

## Rocky 9 and openSUSE arm64 (2026-12-09)

- Rocky Linux 9 arm64: installed the rc.1.9 aarch64 RPM from the release after
  switching the DNF repositories to the Aliyun mirror. The app launched under
  Xvfb and loaded the existing sessions.
- openSUSE Tumbleweed arm64: installed the unsigned RPM with
  `--no-gpg-checks`; the first launch required `alsa-lib`, after which the app
  started under Xvfb. The screenshot shows the shell before profile content
  settled; this is not a session-level acceptance.

Evidence: [arm64-rocky-session.png](../evidence/arm64-rocky-session.png),
[arm64-opensuse-start.png](../evidence/arm64-opensuse-start.png).

## Arch Linux ARM local package (2026-12-09)

Built `packaging/arch/PKGBUILD-ci` inside `menci/archlinuxarm` with the
Aliyun Arch Linux ARM mirror and a local arm64 AppImage:

```text
dshd-linux-bin 0.2.2_rc.1.8-1
```

The build completed; the local AppImage checksum differed from the x86 release
default, so the recipe needs an explicit arm64 checksum for a reproducible
release build.

## Release signing and SBOM verification (2026-12-09)

For rc.1.9:

- `SHA256SUMS.asc` verifies with key `0x1C9A912742C70369`.
- `SBOM.spdx.json.asc` verifies with the same key.
- `SHA256SUMS` lists the arm64 deb and the downloaded file matches
  `579fe05554e1de285ed6354db8090bd60486687b8d321756adc87177bd882734`.

The signing key fingerprint and the public key are in the release assets.

## Release cleanup and vulnerability audit (2026-12-09)

- Deleted obsolete prereleases and tags `v0.2.2-rc.1.2` through
  `v0.2.2-rc.1.7`; retained rc.1.8/rc.1.9 and the two AppImage feed releases.
- Merged Dependabot PRs #11, #12 and #13.
- The open Dependabot alert for `ws` (promo/package-lock.json, high) moved to
  `fixed`; all seven alerts are now fixed.

## Gentoo rc.1.9 emerge (2026-12-10)

Using the USTC Gentoo mirror and a Gentoo stage3 arm64 container:

```text
app-misc/deepseek-harness-bin-0.2.2_rc1_p9
```

`emerge -v --autounmask-write --autounmask-continue` completed with exit 0.
The installed wrapper is `/usr/bin/deepseek-harness`, backed by
`/opt/deepseek-harness/deepseek-harness`. It launched under Xvfb and printed:

```text
dsh web: http://127.0.0.1:33449/?token=...
```

The test profile archive was not available at launch time, so this run proves
the package install and application startup, not a session-level acceptance.

## Gentoo session root cause (2026-12-10)

Clicking Send in the Gentoo package showed a UI error, not a hit-testing failure:

```text
clientTimeZone must be UTC or a valid IANA Area/Location name
(session/invalid-time-zone)
```

The stage3 container had:

```text
/etc/timezone = UTC
/etc/localtime -> ../usr/share/zoneinfo/Factory
TZ unset
```

After setting `/etc/timezone` to `Asia/Shanghai`, linking
`/etc/localtime` to `/usr/share/zoneinfo/Asia/Shanghai`, and launching with
`TZ=Asia/Shanghai`, the session message sent and the model started analysing.
Evidence: [arm64-gentoo-session.png](../evidence/arm64-gentoo-session.png).

Package note: Gentoo/desktop installs should have a valid system timezone;
stage3 containers default to `Factory`.

## Gentoo native retest (2026-12-10)

No VNC and no CDP: Xvfb plus `xdotool` only. After setting the system timezone,
a new Gentoo session received `Gentoo native test`, the model replied, the title
updated to "Gentoo CDP and native tests", and a restart restored the session and
reply.

Evidence: [arm64-gentoo-native-session.png](../evidence/arm64-gentoo-native-session.png).

## Gentoo after removing VNC/CDP (2026-12-10)

Removed `x11-misc/x11vnc`, `dev-python/websockify`, `net-libs/libvncserver`
and ran `emerge --depclean` (20 packages removed). Retested with only Xvfb +
xdotool + xwd/ImageMagick:

- New session received `Gentoo noVNC noCDP test`.
- Application showed the model analysing.
- After restarting the application, the session and its pending turn were
  restored.

Evidence: [arm64-gentoo-novnc-removed.png](../evidence/arm64-gentoo-novnc-removed.png),
[arm64-gentoo-novnc-restart.png](../evidence/arm64-gentoo-novnc-restart.png).

## openSUSE text/session fix (2026-12-11)

The blank text came from the reused Fedora Chromium user-data directory on
openSUSE. Launching with a clean HOME containing only `.dsh` (sessions) plus a
private fontconfig cache restored all text and session rendering:

```text
HOME=/tmp/newhome2
FONTCONFIG_FILE=/tmp/fonts-fix.conf
XDG_CACHE_HOME=/tmp/newhome2/.cache
```

A new session received `openSUSE session test` and the model started analysing.
Evidence: [arm64-opensuse-session.png](../evidence/arm64-opensuse-session.png),
[arm64-opensuse-message.png](../evidence/arm64-opensuse-message.png).

## Arch Linux ARM session test (2026-12-11)

Built and installed `dshd-linux-bin 0.2.2_rc.1.8-1` on Arch Linux ARM with the
USTC/TUNA mirrors, then launched it with a clean HOME containing only `.dsh`.
A new session received `Arch ARM64 session test` and the model began the probe.
Evidence: [arm64-arch-session.png](../evidence/arm64-arch-session.png).

## Fedora 44 arm64 session test (2026-12-11)

Installed the rc.1.9 aarch64 RPM on Fedora 44 and launched with a clean HOME
containing only `.dsh`. A new session received `Fedora 44 session test` and the
model began analysing.

Evidence: [arm64-fedora44-session.png](../evidence/arm64-fedora44-session.png).

## arm64 host clarification (2026-12-11)

The arm64 tests above ran on an Apple Silicon arm64 host using Docker Desktop's
`linux/arm64` VM. This is native ARM execution, not x86 emulation. Docker Linux/arm64 is
the accepted arm64 acceptance environment for this project; no separate
non-Docker ARM installation is required.

## Local Flatpak manifest build (2026-12-11)

`packaging/flathub/com.deepseek.harness.local.yml` was built with
`flatpak-builder` on arm64 using SDK/BaseApp 25.08. The build produced a
repository and the app started (`dsh web`), but the metadata-enabled build
stopped at `appstream-compose` because the available Debian `appstream-compose`
CLI does not accept the `--basename` option used by flatpak-builder 1.2.3.
The manifest itself is a self-hosted AppImage repackage, not a Flathub
source-build submission.

## Flatpak manifest with metainfo (2026-12-12)

Adding `appstream-compose: false` to
`packaging/flathub/com.deepseek.harness.local.yml` lets flatpak-builder 1.2.3
finish with the metainfo installed, without invoking the incompatible
`appstream-compose --basename` tool. The resulting repo installed and launched
(`dsh web`). This is the local AppImage-repackage manifest, not the Flathub
source-build submission.
