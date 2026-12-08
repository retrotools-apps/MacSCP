# MacSCP user guide

Use MacSCP to browse remote files, transfer documents and manage SSH tunnels.
It requires macOS 15 or later and runs on Apple Silicon and Intel Macs.
The interface is available in seven languages. This guide uses the English
names of buttons and menus.

## Connect to a server

1. Choose **New connection**.
2. Select **SSH/SFTP**, **S3** or **WebDAV**, then enter the server address.
3. Choose a reusable **Login set**, or enter credentials manually.
4. Scroll to the end of the form to find **Save connection**, which is on by
   default. Directly below the switch, you can
   edit the session name, choose a group, and set the icon and its color.
   The name follows the host until you edit it. If that name is taken, MacSCP
   suggests a free name.
5. Choose **Connect** to connect and save the session after a successful login,
   or **Save** to keep it without connecting. For a one-time connection, turn
   **Save connection** off before choosing **Connect**.

Login sets keep an account reusable across several connections. They can use a
password, private key or local SSH agent; passwords and key passphrases remain
in macOS Keychain. A connection can still use its own credentials when sharing
is not appropriate.

The first time you connect to an SSH server, MacSCP asks you to confirm its
host key. Check the fingerprint with the server administrator before accepting.
If a previously saved key has changed, MacSCP stops the connection. Verify why
it changed before updating the saved key.

To reuse connections from another client, open the **Sessions** menu and choose
the appropriate import action. You can import supported OpenSSH configuration
entries, Cyberduck SFTP/S3 bookmarks, WinSCP INI files and MacSCP exports.
Review the imported settings before connecting: some options from other clients
are not supported.

MacSCP export and Share both create a `.macscp` file. Exports may include
connections, nested groups, tunnels and login sets; Share removes login
identities and secrets. When an imported item already exists, choose whether
to replace it, keep the local item or import a renamed copy. The choice can be
applied to the remaining conflicts.

## Organize your connections

In the connection editor, the session name and group appear above the connection
settings. SSH destination, optional TLS tunneling, and SSH relay settings are
separate compact sections. On a wide window, the icon and its color appear next
to the session name and group; on a narrow window they move below those fields.
Short related fields, such as host and port, share a row when space permits.
Custom icon colors use the compact hue and saturation/brightness picker. Choose
**Use color** to apply the preview, or **Cancel** to keep the existing color.

Use groups and subgroups to keep related connections together. Click a group's
chevron to expand or collapse it, and use its color dot to choose a color.
Dissolving a group keeps the connections it contains.
Use a group's context menu to configure default credentials or an SSH relay for
its subtree. A connection's own setting wins; otherwise the nearest group
setting is used, followed by parent groups. Deleting a group and its contents
requires confirmation and removes the entire subtree. The Delete key also
opens the confirmation for a selected connection.

Open several connections to work in separate tabs. Choose **Disconnect** to
end a file session while keeping its tab available, or press **⌘W** to close
the tab. Use **⌘1–9** to select a tab, or **⌃Tab** and **⌃⇧Tab** to move between tabs.

## Browse and transfer files

The file workspace shows your Mac on the left and the remote server on the right.
Open folders or use the path bar to navigate. **Home**, **Root** and **Up** take
you to common locations.

To upload, drag files or folders from the local pane to the remote pane.
To download, drag them in the opposite direction. You can also select items
and press **Space**, or choose a transfer action from the context menu.
To download directly into a Finder folder or the Desktop, drag remote files
there. Remote folders do not currently provide a Finder file promise; transfer
them to the local pane first. Finder drops also remain unavailable wherever the
current remote location is not writable.

Follow progress in the source tab's transfer queue. If a file already exists,
choose whether to overwrite it, skip it or use another name. You can cancel
transfers and set bandwidth limits. Resuming an interrupted transfer is
available only for supported protocols and operations.

### View or edit a file

Select a file, then choose **File → View** (**F3**) or **File → Edit** (**F4**).
Depending on your keyboard settings, you may need to hold **Fn** as well.

The viewer reads bounded windows rather than downloading the complete remote
file. Keep scrolling to load the adjacent window, or drag the vertical
scrollbar to jump to a position in the full file. The viewer detects binary
content, offers a hexadecimal view and can search supported remote files.
The editor is intentionally limited to UTF-8 text up
to 8 MiB; use the viewer for larger files or binary data. Both open in separate
windows, so you can keep a document open while switching tabs.

- Press **⌘S** to save changes in the editor.
- In the viewer, press **⌘F** to search, then **⌘G** or **⇧⌘G** to move between matches.
- Press **⌘W** to close the document window. If it contains unsaved edits,
  MacSCP asks before discarding them.

Save your edits before disconnecting: disconnecting a session closes its viewer
and editor windows. In **Settings → Open With**, choose a default external
application or associate file extensions with different applications. This path
is not limited to text: any regular remote file can be opened in the configured
Mac application, including documents, spreadsheets and presentations. MacSCP
downloads a temporary copy and uploads saved changes back to the original remote
path.

For SSH connections, directory search can find files by name or look for literal
text in their contents. You can also request a checksum to help compare files;
check the displayed checksum type before comparing values.

### Copy between two remote servers

1. Open two SSH/SFTP sessions.
2. Drag one tab onto the **center** of the other tab. The dragged session
   appears in the left pane. Dropping near a tab's edge reorders tabs instead.
3. Select files and transfer them using drag and drop, **Space**, the context
   menu or the pane's arrow.

The paired header shows the copy route. Between different servers, files pass
through your Mac. When both panes use the same SSH server, account and connection
route, MacSCP can copy directly on that server. Direct copies require a POSIX
shell with `cp`; if the server cannot perform the operation, the copy fails.
Using the same jump host for two different servers does not enable a direct copy.
Different host aliases are not automatically treated as the same server.

Choose **Local / remote view** to return to the usual layout. Both connections
stay open and queued copies continue. Closing a destination tab cancels copies
being sent to it. You cannot copy a file onto itself or a folder into itself.

## Open an SSH terminal

With an SSH connection selected, click **SSH** or press **⌘T**.
MacSCP opens the terminal application configured in Settings, such as Terminal
or iTerm. It builds the system OpenSSH command from the selected saved
connection, including the endpoint, supported jump or gateway route, key or
agent choice, and available password or key-passphrase credentials. The terminal
keeps its own profiles, shell and tools, and its SSH session remains separate
from the native file connection.

## Create and manage tunnels

SSH tunnels forward traffic through a saved SSH connection. Switch to
**Tunnels** and choose **New tunnel**.

1. Choose the forwarding type:
   - **Local forwarding** makes a service reachable through a port on your Mac.
   - **Remote forwarding** opens a listening port on the SSH server.
   - **SOCKS5** provides a local proxy for applications configured to use it.
2. Select the saved SSH connection and enter the required ports and destination.
   The tunnel reuses that connection's login set, host-key trust and supported
   route settings; it does not store a second copy of the credentials.
3. Save the tunnel, then choose **Start**.

For local and SOCKS tunnels, use `127.0.0.1` as the listening address to keep
access limited to your Mac. Use another address only if you intend other
machines to reach the port.

Tunnels run independently of file tabs: disconnecting a file session does not
stop its tunnels. Use **Stop** when you no longer need a tunnel. For an active
local HTTP or HTTPS tunnel, select the compass button to open its local URL in
your browser. Remote, SOCKS5 and generic TCP tunnels do not show this shortcut.

### Find and change a tunnel

In **All tunnels**, turn on **Active only** to show established tunnels,
including those reporting a degraded connection. Turn it off to see stopped,
connecting and reconnecting tunnels too. **Start all** and **Stop all** apply
to all tunnels, even when the filter is enabled. Use groups to start or stop
related tunnels together.

Right-click a tunnel, or open its **…** menu, to rename, duplicate, edit, move
or delete it. Renaming leaves a running tunnel active. Saving changes in the
editor stops the tunnel; start it again to apply the new settings.

Duplicating opens a new tunnel for you to review before saving. Automatic start
is disabled on the copy. For local tunnels, MacSCP suggests a free port; for
remote forwarding, choose another remote listening port yourself.
Deleting a tunnel asks for confirmation and stops it.

### If a port is already in use

Another application, or an earlier SSH process, may already be using the port.
You can choose a different listening port in the tunnel editor.

For a local or SOCKS tunnel, you can also open **… → Free port and restart…**.
Review the listed application names and process IDs before confirming. This
action terminates those processes, forcibly if necessary, and their unsaved
work may be lost. macOS asks for administrator authorization when needed.
MacSCP restarts the tunnel only after successfully freeing the port.
This action cannot free a port on a remote server.

### Start tunnels automatically

In **Settings → Startup**, choose whether to open MacSCP at login, restore
windows or start configured tunnels. Restored file tabs are disconnected until
you connect them. Configure automatic reconnection separately for each tunnel.
The menu bar icon also provides tunnel status and start/stop actions.

To bring MacSCP back to the foreground, click its Dock icon or choose
**Show MacSCP** from the menu bar icon. This also restores a minimized window.
If all main windows have been closed, the same actions open a new window;
previously closed file connections remain disconnected.

## Customize the display

Open **Settings → View** to adjust the sidebar and contrast.

- **Low contrast** shows group colors as tints in the sidebar and on connection
  cards. **High contrast** uses solid group colors and highlights the selected
  group header with the macOS selection color.
- Use **Color group backgrounds** to show or hide group colors. Turning it off
  keeps your saved colors available for later.
- Enable **Compact sidebar** for a simpler list. Connection rows hide status
  dots, protocol labels and tunnel indicators. Tunnel rows hide status dots
  and generated port suffixes. Group color dots are also hidden; your chosen
  identity icons remain visible.

Drag the divider to resize the sidebar. Hiding and showing it keeps the width
you chose in that window.

To personalize a connection or tunnel, open its editor and choose a color and
an icon. Pick from the circular palette or use the color picker for a custom
color. The icon grid combines system symbols, Tabler Outline icons and
application logos. Search by name or keyword, or choose a **Family** to narrow
the selection.

## Diagnose a connection problem

Right-click a connection and choose **Diagnose…**, then **Run check**.
You can run checks before connecting to investigate name resolution or server
reachability. If the connection fails, route tracing can help locate the problem;
a router that does not reply does not necessarily indicate an outage.

For connected SSH sessions, diagnostics can also show server information such
as the operating system, uptime, memory, disk space and network addresses.
Available details depend on the server. Linux and macOS are supported; Windows
results may be incomplete. These checks require no administrator privileges.

Public-IP discovery is optional and disabled by default. If you enable it in
Settings, the server may contact ipify, OpenDNS or Google DNS to identify its
public address.

Use **Throughput test** to measure upload and download speeds between your Mac
and the server. The test creates a temporary file on the server, downloads it
and removes it. You need permission to write there, and your configured bandwidth
limits still apply. The result is not a measurement of your Mac's Internet speed.

Use **Copy report** to share the results with an administrator. Review reports
and logs first: they can include server names and paths. Never share passwords
or private keys. Diagnostic logging is disabled by default and can be enabled
in Settings when troubleshooting.

## Keep MacSCP up to date

For GitHub installations, open **Settings → General → Updates** or choose
**Check for Updates** from the application menu. MacSCP asks before installing
an update and relaunching. If automatic updates are unavailable, download a
package from [GitHub Releases](https://github.com/retrotools-apps/MacSCP/releases).
Choose the installer marked **notarized** for Developer ID signing and Apple
notarization. Legacy ad-hoc packages may require per-application approval on
first launch; the release notes identify each package's signing status.

Mac App Store installations are updated through the Store. If you built MacSCP
from source, rebuild it to update, or install a GitHub package.

## Compatibility and help

MacSCP supports SFTP over SSH, S3-compatible storage and WebDAV. FTP, SMB and AFP
are not supported. SSH connections can use one SSH relay and supported TLS
transport settings. TLS changes the transport to the SSH destination; ProxyJump
authenticates to an intermediate SSH server. Multi-hop jump chains are not
supported. RSA authentication requires
SHA-512 signature support. If SSH agent authentication is rejected after several
attempts, reduce the identities offered by your agent. Route tracing supports
IPv4 only.

When exporting saved connections, follow the export dialog's encryption options
to protect credentials. WinSCP export requires a master password.

Report ordinary bugs through [GitHub Issues](https://github.com/retrotools-apps/MacSCP/issues).
Include the MacSCP version and steps to reproduce the problem, with sensitive
information removed. For a suspected vulnerability, follow the
[security policy](../SECURITY.md).
