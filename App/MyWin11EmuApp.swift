import SwiftUI
import UniformTypeIdentifiers

struct VMConfig {
    var cpuCores: Int = 4
    var memoryMB: Int = 4096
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
    @State private var pickingISO = false
    @State private var pickingDisk = false

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                Form {
                    Section("Hardware") {
                        Stepper("CPU Cores: \(config.cpuCores)", value: $config.cpuCores, in: 1...8)
                        Stepper("RAM: \(config.memoryMB) MB", value: $config.memoryMB, in: 1024...8192, step: 1024)
                    }

                    Section("Windows 11 ARM64 Media") {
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
                            status = QEMUCore.startVM(withArguments: args)
                        }
                    }
                }
                .navigationTitle("MyWin11Emu")
                .fileImporter(isPresented: $pickingISO, allowedContentTypes: [.item]) { result in
                    if case .success(let url) = result { config.isoURL = url }
                }
                .fileImporter(isPresented: $pickingDisk, allowedContentTypes: [.item]) { result in
                    if case .success(let url) = result { config.diskURL = url }
                }
            }
        }
    }
}
