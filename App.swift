import SwiftUI

@MainActor
final class Model: ObservableObject {
    static let shared = Model()

    @Published var connected = false
    @Published var enabled: Bool
    @Published var db: Double
    private var timer: Timer?

    private init() {
        let d = UserDefaults.standard
        enabled = d.object(forKey: "enabled") as? Bool ?? true
        db = d.object(forKey: "db") as? Double ?? 8
        uac_watch {
            // el driver de Apple inicializa la placa al conectarse; esperamos un poco y aplicamos
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { Model.shared.enforce() }
            DispatchQueue.main.async { Model.shared.enforce() }
        }
        // si macOS vuelve a mutear el retorno, lo re-aplicamos
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in Model.shared.enforce() }
        }
        enforce()
    }

    func apply() {
        UserDefaults.standard.set(enabled, forKey: "enabled")
        UserDefaults.standard.set(db, forKey: "db")
        enforce()
    }

    func enforce() {
        var mute: Int32 = 0
        var cur: Double = 0
        guard uac_get(&mute, &cur) else { connected = false; return }
        connected = true
        let wantMute: Int32 = enabled ? 0 : 1
        if mute != wantMute { _ = uac_set_mute(wantMute) }
        if enabled && abs(cur - db) > 0.5 { _ = uac_set_db(db) }
    }
}

struct Panel: View {
    @ObservedObject var m = Model.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Monitoreo del mic").font(.headline)
                Spacer()
                Toggle("", isOn: $m.enabled).toggleStyle(.switch).labelsHidden()
            }
            HStack {
                Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                Slider(value: $m.db, in: -23...8, step: 1)
                Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
            }
            .disabled(!m.enabled || !m.connected)
            HStack {
                Circle().fill(m.connected ? .green : .red).frame(width: 7, height: 7)
                Text(m.connected ? "Placa conectada" : "Placa no conectada")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%+.0f dB", m.db)).font(.caption).monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Divider()
            Button("Salir") { NSApp.terminate(nil) }
                .buttonStyle(.borderless)
        }
        .padding(14)
        .frame(width: 260)
        .onChange(of: m.enabled) { _, _ in m.apply() }
        .onChange(of: m.db) { _, _ in m.apply() }
    }
}

@main
struct SidetoneBarApp: App {
    @StateObject private var m = Model.shared

    var body: some Scene {
        MenuBarExtra {
            Panel()
        } label: {
            Image(systemName: !m.connected ? "mic.badge.xmark" : (m.enabled ? "mic.fill" : "mic.slash"))
        }
        .menuBarExtraStyle(.window)
    }
}
