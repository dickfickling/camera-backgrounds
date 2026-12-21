import SwiftUI

@MainActor
final class Rotator: ObservableObject {
    static let shared = Rotator()

    @Published private(set) var images: [String]
    @Published private(set) var current: String?
    @Published private(set) var errorMessage: String?
    @Published var seconds: Int { didSet { save(); schedule() } }
    @Published var isRotating: Bool { didSet { save(); schedule() } }

    private var timer: Timer?
    private let defaults = UserDefaults.standard
    private let worker = DispatchQueue(label: "camera-bg")

    private init() {
        images = defaults.stringArray(forKey: "images") ?? []
        current = defaults.string(forKey: "current")
        seconds = defaults.object(forKey: "seconds") as? Int ?? 1800
        isRotating = defaults.object(forKey: "isRotating") as? Bool ?? true
        schedule()
    }

    func add(_ sources: [URL]) {
        errorMessage = nil
        worker.async {
            for source in sources {
                do {
                    let name = try importImage(from: source)
                    DispatchQueue.main.async {
                        self.images.append(name)
                        self.save()
                    }
                } catch {
                    self.report(error)
                }
            }
        }
    }

    func remove(_ name: String) {
        if name == current, images.count > 1 { next() }
        images.removeAll { $0 == name }
        if name == current { current = nil }
        save()
        worker.async {
            do {
                try FileManager.default.removeItem(at: backgroundsFolder.appending(path: name))
            } catch {
                self.report(error)
            }
        }
    }

    func next() {
        guard !images.isEmpty else { return }
        let currentIndex = current.flatMap { images.firstIndex(of: $0) } ?? -1
        show(images[(currentIndex + 1) % images.count])
    }

    func show(_ name: String) {
        errorMessage = nil
        current = name
        save()
        schedule()
        worker.async {
            do {
                try setBackground(backgroundsFolder.appending(path: name))
            } catch {
                self.report(error)
            }
        }
    }

    private func schedule() {
        timer?.invalidate()
        timer = nil
        guard isRotating else { return }
        timer = Timer.scheduledTimer(withTimeInterval: Double(seconds), repeats: true) { _ in
            MainActor.assumeIsolated { self.next() }
        }
    }

    private func save() {
        defaults.set(images, forKey: "images")
        defaults.set(current, forKey: "current")
        defaults.set(seconds, forKey: "seconds")
        defaults.set(isRotating, forKey: "isRotating")
    }

    nonisolated private func report(_ error: Error) {
        DispatchQueue.main.async { self.errorMessage = error.localizedDescription }
    }
}

struct ContentView: View {
    @ObservedObject var rotator: Rotator

    private let intervals = [5, 15, 30, 60, 300, 900, 1800, 3600, 14400, 86400]
    private let columns = Array(repeating: GridItem(.fixed(96)), count: 3)
    private let privacySettings = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if rotator.images.isEmpty {
                Text("Add images to rotate through.")
                    .foregroundStyle(.secondary)
            } else {
                ScrollView {
                    LazyVGrid(columns: columns) {
                        ForEach(rotator.images, id: \.self, content: thumbnail)
                    }
                    .padding(2)
                }
                .frame(height: min(CGFloat((rotator.images.count + 2) / 3) * 64, 256))
            }

            HStack {
                Button("Add Images…", action: chooseImages)
                Spacer()
                Button("Next") { rotator.next() }
                    .disabled(rotator.images.isEmpty)
            }

            Toggle("Rotate automatically", isOn: $rotator.isRotating)
            Picker("Every", selection: $rotator.seconds) {
                ForEach(intervals, id: \.self) { Text(label($0)).tag($0) }
            }
            .disabled(!rotator.isRotating)

            if let message = rotator.errorMessage {
                Text(message).font(.caption).foregroundStyle(.red)
                Button("Open Full Disk Access Settings") { NSWorkspace.shared.open(privacySettings) }
            }

            Divider()
            Button("Quit") { NSApp.terminate(nil) }
        }
        .padding()
        .frame(width: 344)
    }

    private func thumbnail(_ name: String) -> some View {
        Button { rotator.show(name) } label: {
            Image(nsImage: NSImage(contentsOf: backgroundsFolder.appending(path: name)) ?? NSImage())
                .resizable()
                .scaledToFill()
                .frame(width: 96, height: 54)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay {
                    if name == rotator.current {
                        RoundedRectangle(cornerRadius: 6).stroke(Color.accentColor, lineWidth: 3)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Use this background")
        .overlay(alignment: .topTrailing) {
            Button { rotator.remove(name) } label: {
                Image(systemName: "xmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
            }
            .buttonStyle(.plain)
            .padding(3)
            .accessibilityLabel("Remove image")
        }
    }

    private func label(_ seconds: Int) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.days, .hours, .minutes, .seconds], width: .wide))
    }

    private func chooseImages() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        NSApp.activate()
        if panel.runModal() == .OK { rotator.add(panel.urls) }
    }
}

@main
struct CameraBackgroundsApp: App {
    private let rotator = Rotator.shared

    var body: some Scene {
        MenuBarExtra("Camera Backgrounds", systemImage: "photo.on.rectangle.angled") {
            ContentView(rotator: rotator)
        }
        .menuBarExtraStyle(.window)
    }
}
