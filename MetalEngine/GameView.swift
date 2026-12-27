import SwiftUI
import MetalKit
import GameController
import UniformTypeIdentifiers

struct GameView: View {
    @State private var movement = CGSize.zero
    @State private var jumpPulse = 0
    @State private var attackPulse = 0
    @State private var forcePulse = 0
    @State private var dodgePulse = 0
    @State private var resetPulse = 0
    @State private var missionStatus = "ENGAGE THE RELAY GUARD"
    @State private var playerHealth: Float = 100
    @State private var enemyHealth: Float = 100
    @State private var saberCooldown: Float = 0
    @State private var forceCooldown: Float = 0
    @State private var dodgeCooldown: Float = 0
    @State private var showingCharacterImporter = false
    @State private var characterImportStatus = ""

    var body: some View {
        ZStack {
            MetalGameSurface(movement: movement, jumpPulse: jumpPulse,
                             attackPulse: attackPulse, forcePulse: forcePulse, dodgePulse: dodgePulse, resetPulse: resetPulse,
                             onStatusChange: { status, player, enemy, saber, force, dodge in
                                 missionStatus = status
                                 playerHealth = player
                                 enemyHealth = enemy
                                 saberCooldown = saber
                                 forceCooldown = force
                                 dodgeCooldown = dodge
                             })
                .ignoresSafeArea()

            VStack {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("LEGACY OF THE FORCE")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .tracking(2.4)
                        Text("THE ABANDONED RELAY")
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 8) {
                        Text("PROTOTYPE")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .tracking(1.5)
                            .foregroundStyle(.cyan)
                        HStack(spacing: 7) {
                            Button("IMPORT CHARACTER") { showingCharacterImporter = true }
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 9).padding(.vertical, 7)
                                .background(.black.opacity(0.55), in: Capsule())
                                .overlay(Capsule().stroke(.cyan.opacity(0.75), lineWidth: 1))
                            Button("RESTART") { resetPulse += 1 }
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 9).padding(.vertical, 7)
                                .background(.black.opacity(0.55), in: Capsule())
                                .overlay(Capsule().stroke(.white.opacity(0.35), lineWidth: 1))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 15)
                HStack(spacing: 18) {
                    statusMeter("JEDI", value: playerHealth, tint: .cyan)
                    statusMeter("GUARD", value: enemyHealth, tint: .red)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ABILITIES").font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.75))
                        HStack(spacing: 8) {
                            abilityMeter("SABER", cooldown: saberCooldown, duration: 0.42, tint: .red)
                            abilityMeter("FORCE", cooldown: forceCooldown, duration: 2.5, tint: .cyan)
                            abilityMeter("DODGE", cooldown: dodgeCooldown, duration: 1.25, tint: .yellow)
                        }
                    }
                    Spacer()
                    Text(missionStatus)
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(missionStatus == "MISSION COMPLETE" ? .green : (missionStatus == "YOU WERE DEFEATED" ? .red : .white))
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                Spacer()
                HStack(alignment: .bottom) {
                    MovementPad(value: $movement)
                    Spacer()
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            controlButton("DODGE", tint: .yellow) { dodgePulse += 1 }
                            controlButton("FORCE", tint: .cyan) { forcePulse += 1 }
                        }
                        HStack(spacing: 12) {
                            controlButton("JUMP", tint: .white) { jumpPulse += 1 }
                            controlButton("SABER", tint: .red) { attackPulse += 1 }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 22)
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .fileImporter(isPresented: $showingCharacterImporter,
                      allowedContentTypes: [UTType(filenameExtension: "glb")!, UTType(filenameExtension: "gltf")!, UTType(filenameExtension: "usdz")!, UTType(filenameExtension: "usd")!, UTType(filenameExtension: "obj")!, UTType(filenameExtension: "dae")!, UTType(filenameExtension: "stl")!, UTType(filenameExtension: "ply")!],
                      allowsMultipleSelection: true) { result in
            importCharacterFiles(result)
        }
        .overlay(alignment: .top) {
            if !characterImportStatus.isEmpty {
                Text(characterImportStatus)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .padding(9)
                    .background(.black.opacity(0.82), in: Capsule())
                    .padding(.top, 78)
            }
        }
    }

    private func importCharacterFiles(_ result: Result<[URL], Error>) {
        do {
            let urls = try result.get()
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let folder = documents.appendingPathComponent("Characters", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var imported = 0
            for source in urls {
                let hasAccess = source.startAccessingSecurityScopedResource()
                defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }
                let destination = folder.appendingPathComponent(source.lastPathComponent)
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: source, to: destination)
                imported += 1
            }
            characterImportStatus = "IMPORTED \(imported) CHARACTER FILE(S) — AUTO-LOADING"
        } catch {
            characterImportStatus = "IMPORT FAILED: \(error.localizedDescription)"
        }
    }

    private func statusMeter(_ title: String, value: Float, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.75))
            ProgressView(value: Double(max(0, value)), total: 100).tint(tint).frame(width: 112)
        }
    }

    private func abilityMeter(_ title: String, cooldown: Float, duration: Float, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(cooldown <= 0.02 ? "READY" : title)
                .font(.system(size: 7, weight: .bold, design: .monospaced))
                .foregroundStyle(cooldown <= 0.02 ? tint : .white.opacity(0.7))
            ProgressView(value: Double(max(0, duration - cooldown)), total: Double(duration))
                .tint(tint).frame(width: 48)
        }
    }

    private func controlButton(_ title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1)
                .foregroundStyle(.white)
                .frame(width: 66, height: 66)
                .background(.black.opacity(0.48), in: Circle())
                .overlay(Circle().stroke(tint.opacity(0.8), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}

private struct MovementPad: View {
    @Binding var value: CGSize

    var body: some View {
        ZStack {
            Circle().fill(.black.opacity(0.35)).frame(width: 124, height: 124)
            Circle().stroke(.white.opacity(0.45), lineWidth: 1.5).frame(width: 124, height: 124)
            Circle().fill(.white.opacity(0.72)).frame(width: 48, height: 48)
                .offset(value)
        }
        .contentShape(Circle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { gesture in
                let dx = gesture.translation.width
                let dy = gesture.translation.height
                let length = max(1, hypot(dx, dy))
                let scale = min(1, 38 / length)
                value = CGSize(width: dx * scale, height: dy * scale)
            }
            .onEnded { _ in value = .zero })
        .accessibilityLabel("Movement joystick")
    }
}

private struct MetalGameSurface: UIViewRepresentable {
    let movement: CGSize
    let jumpPulse: Int
    let attackPulse: Int
    let forcePulse: Int
    let dodgePulse: Int
    let resetPulse: Int
    let onStatusChange: (String, Float, Float, Float, Float, Float) -> Void

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.colorPixelFormat = .bgra8Unorm
        view.depthStencilPixelFormat = .depth32Float
        view.preferredFramesPerSecond = 60
        view.isPaused = false
        view.enableSetNeedsDisplay = false
        view.framebufferOnly = true
        view.clearColor = MTLClearColor(red: 0.018, green: 0.028, blue: 0.045, alpha: 1)
        let renderer = MetalRenderer(view: view)
        context.coordinator.renderer = renderer
        renderer?.onStatusUpdate = onStatusChange
        view.delegate = renderer
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.drag(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {
        context.coordinator.renderer?.onStatusUpdate = onStatusChange
        context.coordinator.renderer?.setMovement(x: Float(movement.width / 38), y: Float(movement.height / 38))
        context.coordinator.renderer?.setActionPulses(jump: jumpPulse, attack: attackPulse, force: forcePulse, dodge: dodgePulse, reset: resetPulse)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var renderer: MetalRenderer?
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let view = gestureRecognizer.view else { return false }
            return touch.location(in: view).x > view.bounds.width * 0.46
        }

        @objc func drag(_ gesture: UIPanGestureRecognizer) {
            let delta = gesture.translation(in: gesture.view)
            renderer?.look(deltaX: Float(delta.x), deltaY: Float(delta.y))
            gesture.setTranslation(.zero, in: gesture.view)
        }
    }
}
