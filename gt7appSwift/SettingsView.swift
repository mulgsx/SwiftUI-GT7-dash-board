import SwiftUI

struct SettingsView: View {
    @Environment(GT7Service.self) private var service
    @AppStorage("ps5_ip") private var savedIP = "192.168.0.0"
    @State private var ipText = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section("PlayStation IP") {
                    TextField("192.168.0.50", text: $ipText)
                        .keyboardType(.decimalPad)
                        .autocorrectionDisabled()
                }

                Section {
                    Button(action: toggleConnection) {
                        HStack {
                            Spacer()
                            Text(service.isConnected ? "Disconnect" : "Connect")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }
                    .listRowBackground(service.isConnected ? Color.red : Color.green)
                    .foregroundColor(.white)
                }

                Section("Status") {
                    LabeledContent("Status") {
                        Text(service.status)
                            .foregroundColor(statusColor)
                    }
                    LabeledContent("Received Packets") {
                        Text("\(service.packetCount)")
                            .monospacedDigit()
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                ipText = savedIP
            }
        }
    }

    private func toggleConnection() {
        if service.isConnected {
            service.disconnect()
        } else {
            let ip = ipText.trimmingCharacters(in: .whitespaces)
            guard !ip.isEmpty else { return }
            savedIP = ip
            service.connect(to: ip)
        }
    }

    private var statusColor: Color {
        if service.status.contains("Receiving") { return .green }
        if service.status.contains("error") || service.status.contains("Error") || service.status.contains("Failed") { return .red }
        return .orange
    }
}

#Preview {
    SettingsView()
        .environment(GT7Service())
}
