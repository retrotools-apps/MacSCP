import AppKit
import Foundation
import MacSCPTestSupport
import SwiftUI
import Testing
@testable import MacSCPAppKit
@testable import macSCPCore

@Suite("Connection form regressions")
@MainActor
struct ConnectionFormRegressionTests {
    @Test func cancellingAnIncompleteNewFormDoesNotValidateOrDial() {
        let form = ConnectionViewModel(connector: { _, _ in
            Issue.record("Cancelling a form must not open a connection")
            throw CancellationError()
        })
        let tab = SessionTab(connectionViewModel: form, certificateBridge: CertificatePromptBridge(),
                             limiter: BandwidthLimiter(), maxConcurrent: 2)
        form.host = ""
        form.shouldSaveSession = true
        form.saveName = ""
        form.password = "discarded-fixture"
        tab.dismissNewConnectionForm()
        #expect(tab.isNewConnectionFormDismissed)
        #expect(form.state == .idle)
        #expect(form.password.isEmpty)
        #expect(form.shouldSaveSession)
    }

    @Test func keySelectionStartsInSSHWithoutATypedPath() {
        let home = URL(fileURLWithPath: "/Users/fixture", isDirectory: true)
        #expect(SSHKeyFileSelection.initialDirectory(currentPath: "", home: home).path == "/Users/fixture/.ssh")
        #expect(SSHKeyFileSelection.initialDirectory(currentPath: "~/keys/key", home: home).path == "/Users/fixture/keys")
        #expect(SSHKeyFileSelection.initialDirectory(currentPath: "/other/keys/key", home: home).path == "/other/keys")
        #expect(SSHKeyFileSelection.initialDirectory(currentPath: "key", home: home).path == "/Users/fixture/.ssh")
    }

    @Test func aDismissedFormCannotHideAHostKeyTrustDecision() {
        #expect(DetailSurfacePlan.surface(liveness: nil, hostKeyPromptPending: false,
            connectAttemptFailed: false, describesLostConnection: false,
            unacknowledgedFailure: false, formMode: .new, overviewSession: nil,
            newFormDismissed: true) == .dismissedForm)
        #expect(DetailSurfacePlan.surface(liveness: .connecting, hostKeyPromptPending: true,
            connectAttemptFailed: false, describesLostConnection: false,
            unacknowledgedFailure: false, formMode: .new, overviewSession: nil,
            newFormDismissed: true) == .form)
    }

    @Test func theCompactWindowFitsTheFormAndTheWidestSidebar() {
        #expect(MainWindowSizePlan.formSize.width >= CGFloat(SettingsStore.sidebarWidthRange.upperBound) + 500)
    }

    @Test(.timeLimit(.minutes(1)), arguments: [520, 800])
    func newSessionFieldsScrollWithTheSaveSwitch(width: Int) async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let keys = ManagedKeyStore(directory: directory)
        let list = SessionListViewModel(store: SessionStore(directory: directory), secrets: NoSecretsStore(),
            auditStore: AuditLogStore(directory: directory), loginSetStore: LoginSetStore(directory: directory), keys: keys)
        let model = ConnectionViewModel(connector: { _, _ in throw CancellationError() })
        model.jumpEnabled = true
        model.host = "files.example.invalid"
        model.saveName = "Fixture session"
        let view = ConnectionFormView(viewModel: model, sessionList: list, managedKeyStore: keys,
            secretStore: NoSecretsStore(), currentReconnectAttempt: { UUID() }, onConnected: { _, _ in })
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: NSRect(x: -3000, y: -3000, width: width, height: 560),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        window.orderBack(nil)
        defer { window.close() }

        func controls<T: NSView>(_ type: T.Type, in view: NSView) -> [T] {
            if let control = view as? T { return [control] }
            return view.subviews.flatMap { controls(type, in: $0) }
        }
        for save in [true, false, true] {
            model.shouldSaveSession = save
            try await pollUntil("the save switch reflects the new form state") {
                host.layoutSubtreeIfNeeded()
                let toggle = controls(NSSwitch.self, in: host).first
                return toggle?.state == (save ? .on : .off)
            }
            let toggle = try #require(controls(NSSwitch.self, in: host).first)
            let server = try #require(controls(NSTextField.self, in: host).first { $0.stringValue == model.host })
            let scroll = try #require(server.enclosingScrollView)
            #expect(toggle.enclosingScrollView === scroll)
            let fields = controls(NSTextField.self, in: host).filter { $0.stringValue == model.saveName && $0.isEditable }
            if save {
                let name = try #require(fields.first)
                #expect(fields.count == 1)
                #expect(name.enclosingScrollView === scroll)
                let document = try #require(scroll.documentView)
                #expect(document.bounds.height > scroll.contentView.bounds.height)
                name.scrollToVisible(name.bounds)
                #expect(scroll.documentVisibleRect.intersects(name.convert(name.bounds, to: document)))
                #expect(name.convert(name.bounds, to: nil).maxY <= toggle.convert(toggle.bounds, to: nil).minY)
            } else {
                #expect(fields.isEmpty)
            }
        }
    }

    @Test func connectionFormScrollbarStaysDiscoverable() {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay

        PersistentVerticalScroller.configure(scrollView)

        #expect(scrollView.hasVerticalScroller)
        #expect(!scrollView.autohidesScrollers)
        #expect(scrollView.scrollerStyle == .legacy)
        #expect(scrollView.verticalScroller?.controlSize == .small)
    }

    @Test func appKitDoesNotStartInsideAnAsyncMainJob() throws {
        let main = SourceCorpus.url(of: .sources).appendingPathComponent("MacSCPMain/Main.swift")
        let code = try SourceCorpus.code(of: main)
        #expect(code.contains("static func main()"))
        #expect(code.contains("AppMain.main()"))
        #expect(code.contains("SSHTLSTransport.runProxyMainIfRequested"))
        #expect(!code.contains("static func main() async"))
        #expect(!code.contains("await"))
    }
}
