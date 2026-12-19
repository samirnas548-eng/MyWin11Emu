import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct VMConfig {
    var cpuCores: Int = 4
    var memoryMB: Int = 4096
    var uefiURL: URL?
    var isoURL: URL?
    var diskURL: URL?

    func qemuArguments() -> [String] {
        var args = [
            "-M", "virt,highmem=on",
            "-accel", "tcg,thread=multi",
            "-cpu", "cortex-a72",
            "-smp", "\(cpuCores)",
            "-m", "\(memoryMB)"
        ]
        if let uefiURL {
            args += ["-drive", "if=pflash,format=raw,readonly=on,file=\(uefiURL.path)"]
        }
        if let isoURL {
            args += ["-cdrom", isoURL.path]
        }
        if let diskURL {
            args += ["-drive", "file=\(diskURL.path),if=virtio"]
        }
        return args
    }
}

@main
struct MyWin11EmuApp: App {
    @State private var config = VMConfig()
    @State private var status = "Idle — ready to configure"
    @State private var logs: [String] = ["[boot] Console initialized. Ready to configure VM."]
    @State private var pickingUEFI = false
    @State private var pickingISO = false
    @State private var pickingDisk = false

    private func appendLog(_ message: String) {
        let stamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.append("[\(stamp)] \(message)")
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Form {
                    Section("Hardware") {
                        Stepper("CPU Cores: \(config.cpuCores)", value: $config.cpuCores, in: 1...8)
                        Stepper("RAM: \(config.memoryMB) MB", value: $config.memoryMB, in: 1024...8192, step: 1024)
                    }

                    Section("Windows 11 ARM64 Media") {
                        Button(config.uefiURL?.lastPathComponent ?? "Select UEFI Firmware (.fd/.bin)") {
                            pickingUEFI = true
                        }
                        Button(config.isoURL?.lastPathComponent ?? "Select Win11 ARM64 ISO") {
                            pickingISO = true
                        }
                        Button(config.diskURL?.lastPathComponent ?? "Select Virtual Disk (.qcow2/.img)") {
                            pickingDisk = true
                        }
                    }

                    Section("QEMU Command Preview") {
                        Text(config.qemuArguments().joined(separator: " "))
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }

                    Section("Runtime") {
                        Text(status)
                        Button("Start VM Core") {
                            let args = config.qemuArguments()
                            appendLog("Launching QEMU with \(args.count) arguments...")
                            let result = QEMUCore.startVM(withArguments: args)?? "QEMUCore returned nil."
                            status = result
                            appendLog(result)
                        }
                    }

                    Section("Console & Display Log") {
                        ScrollViewReader { proxy in
                            ScrollView {
                                LazyVStack(alignment: .leading, spacing: 4) {
                                    ForEach(Array(logs.enumerated()), id: \.offset) { index, line in
                                        Text(line)
                                            .font(.caption2.monospaced())
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .textSelection(.enabled)
                                            .id(index)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .frame(height: 180)
                            .onChange(of: logs.count) { _ in
                                if !logs.isEmpty {
                                    withAnimation {
                                        proxy.scrollTo(logs.count - 1, anchor: .bottom)
                                    }
                                }
                            }
                        }

                        HStack {
                            Button("Copy Log") {
                                UIPasteboard.general.string = logs.joined(separator: "\n")
                                appendLog("Copied console log to clipboard.")
                            }
                            Spacer()
                            Button("Clear Log", role: .destructive) {
                                logs = ["[boot] Log cleared."]
                            }
                        }
                        .font(.footnote)
                    }
                }
                .navigationTitle("MyWin11Emu")
                .fileImporter(isPresented: $pickingUEFI, allowedContentTypes: [.data, .item]) { result in
                    if case .success(let url) = result {
                        config.uefiURL = url
                        appendLog("Selected UEFI firmware: \(url.lastPathComponent)")
                    }
                }
                .fileImporter(isPresented: $pickingISO, allowedContentTypes: [.item]) { result in
                    if case .success(let url) = result {
                        config.isoURL = url
                        appendLog("Selected ISO: \(url.lastPathComponent)")
                    }
                }
                .fileImporter(isPresented: $pickingDisk, allowedContentTypes: [.item]) { result in
                    if case .success(let url) = result {
                        config.diskURL = url
                        appendLog("Selected disk: \(url.lastPathComponent)")
                    }
                }
            }
        }
    }
}
