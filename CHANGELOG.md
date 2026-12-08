# Changelog

## [1.5.3] (2026-12-08)

### Highlights

* **connections:** Save new connections by default. The session name follows the host until you edit it. Scroll to the end of the form to set the name, group, icon and color under the Save connection switch.
* **appearance:** Selected groups use the macOS selection highlight in high contrast. Group colors are easier to distinguish in the subtle color mode.

## [1.5.2] (2026-11-18)

### Highlights

* **files:** Scroll across preview windows in text and hexadecimal mode, or drag the vertical scrollbar to jump anywhere in a large file.

## [1.5.1] (2026-11-16)

### Highlights

* **interface:** Restore the main window from the Dock or Show MacSCP after background startup, hiding, minimizing or closing all main windows.

## [1.5.0] (2026-11-14)

### Highlights

* **transfers:** Faster SFTP transfers on high-latency links and a compact transfer panel that follows active files.
* **connections:** Restore local and remote folders, with automatic home fallback when unavailable.
* **diagnostics:** Keep recent connections and compact offline server summaries, with improved network, account and disk reporting.
* **security:** Replace changed SSH host keys explicitly from a readable warning and record the operation in connection history.

## [1.4.4] (2026-11-04)

### Highlights

* **portability:** Export nested groups, TLS tunnels and reusable login sets with strict, user-controlled import conflict handling.
* **organization:** Move connections and tunnels by drag and drop, delete complete groups safely, and inherit credentials or SSH relays from groups.
* **interface:** Reworked the connection editor into compact SSH, TLS and relay sections and added a native graphite-and-jade application icon.
* **reliability:** Preserve shared Keychain secrets while replacing or deleting imported and grouped configurations.

## [1.4.2] (2026-11-04)

### Highlights

* **updates:** Restored Sparkle update ordering and reject releases with non-increasing builds.
* **interface:** Prevented the native Share menu from stalling sidebar hover and selection.
* **security:** Removed a compiled vendor artifact containing upstream build-path metadata.

## [1.4.1] (2026-11-03)

### Highlights

* **distribution:** Developer ID signing, Apple notarization and GitHub provenance now run in one protected release workflow.

## [1.4.0] (2026-11-03)

### Highlights

* **sharing:** Export or share connections, groups, tunnels and login sets in one portable `.macscp` archive.
* **connections:** Open SSH terminals directly and start on All Connections instead of an empty connection form.
* **interface:** Improved connection actions and made lost tunnels clearly offer Restart.

## [1.2.2] (2026-10-30)

### Highlights

* **interface:** Improved group colors, sidebar status visibility and tunnel connection-count stability.
* **documentation:** Added public privacy and support pages.

## [1.2.1] (2026-10-28)

### Highlights

* **icons:** Expanded the Tabler Outline catalogue and refined sidebar behavior.
* **maintenance:** Hardened releases and aligned vendored SwiftNIO locks.

## [1.2.0] (2026-10-27)

### Highlights

* **appearance:** Reminders-inspired contrast, appearance pickers and compact sidebars.
* **tunnels:** Filtering, management menus and confirmed port recovery.
* **fixes:** Preserved sidebar width, fixed first SSH launch and removed the integrated terminal.

## [1.0.0] (2026-10-25)

### Highlights

* **transfers:** Transfer files and folders with SFTP over SSH, S3-compatible storage and WebDAV, with queues, conflict handling, bandwidth limits and checksums.
* **connections:** Organize saved connections and reusable logins in nested groups with searchable icons, custom colors and a native macOS interface.
* **tunnels:** Manage local and remote SSH forwarding and SOCKS5, with jump hosts, TLS gateways, automatic startup and reconnection.
* **files:** Edit UTF-8 documents, preview text and hexadecimal data in bounded windows, and search SSH folders without downloading complete files.
* **workflows:** Pair two SCP tabs for remote-to-remote copies through the Mac, or server-side copies on the same SSH endpoint. Open external editors and SSH terminals.
* **diagnostics:** Check the configured connection route, trace failed connections, inspect connected-server information and measure upload/download throughput in Mbit/s.
* **security:** Keep saved passwords and passphrases in macOS Keychain. Confirm unknown SSH host keys; changed host keys stop the connection.
* **languages:** Use MacSCP in English, French, German, Spanish, Italian, Romanian or Polish.
* **updates:** Install direct-distribution updates through signed Sparkle feeds and archives, with explicit installation and relaunch confirmation.
