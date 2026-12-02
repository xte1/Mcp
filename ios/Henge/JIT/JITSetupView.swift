// SPDX-License-Identifier: GPL-2.0-or-later
import SwiftUI
import UniformTypeIdentifiers

/// The JIT walkthrough: pick a way in, follow its numbered steps, end with JIT on.
///
/// Three ways in. Pairing on this iPhone (iOS 27) and a pairing file made on a
/// computer both lead to Built-in StikJIT and share the last two steps,
/// LocalDevVPN and enabling. StikDebug has its own short page. Presented from
/// onboarding, Settings › JIT, and whenever Start finds JIT not set up.
struct JITSetupFlow: View {
    enum Step: Hashable { case pairOnDevice, importFile, connect, enable, stikDebug, trollStore, jailbreak }

    @ObservedObject private var jit = JITCoordinator.shared
    @ObservedObject private var pairing = OnDevicePairing.shared
    @State private var path: [Step] = []
    @State private var importing = false
    @Environment(\.dismiss) private var dismiss

    private var device: String { OnDevicePairing.deviceKind }

    var body: some View {
        NavigationStack(path: $path) {
            choose
                .hengeDestination(for: Step.self) { step in
                    switch step {
                    case .pairOnDevice: pairOnDevice
                    case .importFile: importFile
                    case .connect: connect
                    case .enable: enable
                    case .stikDebug: stikDebug
                    case .trollStore: trollStore
                    case .jailbreak: jailbreak
                    }
                }
        }
        .tint(Theme.accent)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.propertyList, .data]) { result in
            switch result {
            case .success(let url): jit.importPairingFile(url)
            case .failure(let failure):
                HengeLog.log("jit", "pairing import failed: \(failure.localizedDescription)")
            }
        }
        .onAppear {
            jit.refreshPairingStatus()
            pairing.reset()
            // A failed enable from the Library lands on the step that can fix it.
            if jit.error != nil, jit.hasPairing, jit.resolvedMethod == .builtIn {
                path = [.enable]
            }
            HengeLog.log("ui", "JIT walkthrough opened")
        }
        // Swiping the sheet away, or a copy shown from onboarding, must not
        // leave a request to show it again behind.
        .onDisappear { jit.showSetup = false }
    }

    private func close() {
        jit.showSetup = false
        dismiss()
    }

    // MARK: Choose

    private var choose: some View {
        page(symbol: "bolt.fill", title: "Turn on JIT",
             subtitle: "A Mac needs memory it can write and then run, which on iOS only an attached "
                     + "debugger can grant. Choose how your \(device) gets one.") {
            VStack(spacing: 10) {
                let builtIn = HengeBuiltInJIT.unavailableReason
                way("Pair on this \(device)", symbol: "iphone.radiowaves.left.and.right",
                    detail: "iOS 27 or later · no computer") {
                    path.append(.pairOnDevice)
                }
                .disabled(builtIn != nil || !OnDevicePairing.isSupported)
                if let builtIn {
                    Text(builtIn).font(.caption).foregroundStyle(.secondary)
                }

                way("Import a pairing file", symbol: "doc.badge.plus",
                    detail: "Made on a Mac or another computer") {
                    path.append(.importFile)
                }

                way("StikDebug", symbol: "ladybug",
                    detail: "Connect to StikDebug on another device") {
                    path.append(.stikDebug)
                }

                way("TrollStore", symbol: "shippingbox",
                    detail: "Install with TrollStore or TrollStore Lite") {
                    path.append(.trollStore)
                }

                way("Jailbreak", symbol: "hammer",
                    detail: "Use a jailbreak that supports JIT") {
                    path.append(.jailbreak)
                }
            }
        }
    }

    private var pairOnDevice: some View {
        page(symbol: "iphone.radiowaves.left.and.right", title: "Pair on this \(device)",
             subtitle: "Pair Henge with this iPhone so its built-in debugger can enable JIT.") {
            VStack(spacing: 14) {
                if pairing.isPairing {
                    ProgressView("Pairing…")
                        .frame(maxWidth: .infinity)
                } else if pairing.isPaired {
                    Label("This device is paired", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Label("Not paired yet", systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("On iOS 27, pairing is completed in Settings. Henge will open the required system flow.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    Task { await pairing.pair() }
                } label: {
                    Label("Pair with Henge", systemImage: "link")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(pairing.isPairing)

                if let error = pairing.error {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }

                Button("Continue") { path.append(.connect) }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                    .disabled(!pairing.isPaired)
            }
        }
    }

    private var importFile: some View {
        page(symbol: "doc.badge.plus", title: "Import pairing file",
             subtitle: "Choose the Remote Pairing file exported from a Mac or another supported computer.") {
            VStack(spacing: 14) {
                Label(jit.hasPairing ? "Pairing file imported" : "No pairing file imported",
                      systemImage: jit.hasPairing ? "checkmark.circle.fill" : "doc")
                    .foregroundStyle(jit.hasPairing ? .green : .secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    importing = true
                } label: {
                    Label("Choose pairing file", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                if let error = jit.error {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }

                Button("Continue") { path.append(.connect) }
                    .buttonStyle(.bordered)
                    .frame(maxWidth: .infinity)
                    .disabled(!jit.hasPairing)
            }
        }
    }

    // MARK: Connect

    private var connect: some View {
        page(symbol: "network", title: "Connect LocalDevVPN",
             subtitle: "Keep LocalDevVPN connected while Henge enables JIT. The tunnel lets the built-in helper reach the paired device.") {
            VStack(alignment: .leading, spacing: 14) {
                Label("Connect to Wi-Fi first", systemImage: "wifi")
                Label("Open LocalDevVPN and connect its tunnel", systemImage: "network")
                Label("Temporarily disconnect other VPN profiles", systemImage: "arrow.left.arrow.right")

                Text("Henge uses the LocalDevVPN endpoint configured by its JIT helper. Do not enter a random public VPN address.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button {
                    jit.refreshPairingStatus()
                    path.append(.enable)
                } label: {
                    Text("Continue to JIT")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: Enable

    private var enable: some View {
        page(symbol: "bolt.circle.fill", title: "Enable JIT",
             subtitle: "Make sure LocalDevVPN is connected and your pairing is still valid, then enable JIT.") {
            VStack(spacing: 14) {
                HStack {
                    Text("Pairing")
                    Spacer()
                    Label(jit.hasPairing ? "Ready" : "Missing",
                          systemImage: jit.hasPairing ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(jit.hasPairing ? .green : .secondary)
                }

                HStack {
                    Text("JIT signing")
                    Spacer()
                    Label(Entitlements.jitAttachAllowed ? "Available" : "Missing",
                          systemImage: Entitlements.jitAttachAllowed ? "checkmark.circle.fill" : "exclamationmark.circle")
                        .foregroundStyle(Entitlements.jitAttachAllowed ? .green : .orange)
                }

                if !Entitlements.jitAttachAllowed {
                    Text("This installation does not have the get-task-allow entitlement. Reinstall using a signing method that preserves it.")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let error = jit.error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    Task { await jit.enable() }
                } label: {
                    if jit.isEnabling {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Label("Enable JIT", systemImage: "bolt.fill")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(jit.isEnabling || !jit.hasPairing)

                Button {
                    jit.refreshPairingStatus()
                } label: {
                    Label("Check setup", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: Other methods

    private var stikDebug: some View {
        page(symbol: "ladybug", title: "StikDebug",
             subtitle: "Use StikDebug on another device to attach a debugger to Henge.") {
            VStack(alignment: .leading, spacing: 12) {
                Text("1. Install and open StikDebug on the other device.")
                Text("2. Follow its instructions to pair with this device.")
                Text("3. Select Henge as the target process and enable JIT.")
                Text("4. Return to Henge and start your Mac.")
                Text("The exact steps depend on the StikDebug version and iOS version.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var trollStore: some View {
        page(symbol: "shippingbox", title: "TrollStore",
             subtitle: "TrollStore can install apps with the entitlements needed for JIT on supported iOS versions.") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Install Henge using a TrollStore-compatible package and confirm that the installed app retains get-task-allow.")
                Text("TrollStore availability depends on the exact iOS version and device. TrollStore Lite may require a jailbreak.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var jailbreak: some View {
        page(symbol: "hammer", title: "Jailbreak",
             subtitle: "A compatible jailbreak may provide another way to enable JIT.") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Use only a jailbreak that supports your exact device and iOS version.")
                Text("Follow the jailbreak project's own instructions to enable JIT for Henge.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Components

    private func page<Content: View>(
        symbol: String,
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Image(systemName: symbol)
                    .font(.system(size: 42, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 24)

                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.largeTitle.bold())
                    Text(subtitle)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                content()
            }
            .padding(20)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close", action: close)
            }
        }
    }

    private func way(
        _ title: String,
        symbol: String,
        detail: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title2)
                    .frame(width: 34)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline)
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}
