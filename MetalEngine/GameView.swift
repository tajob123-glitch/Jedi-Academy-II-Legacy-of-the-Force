import SwiftUI
import MetalKit
import SceneKit
import GLTFKit2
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
    @State private var characterImportRevision = 0
    @State private var playerWorldPosition = SIMD3<Float>(0, 0, 8)
    @State private var playerWorldYaw: Float = 0
    @State private var playerCameraPitch: Float = -0.12

    var body: some View {
        ZStack {
            MetalGameSurface(movement: movement, jumpPulse: jumpPulse,
                             attackPulse: attackPulse, forcePulse: forcePulse, dodgePulse: dodgePulse, resetPulse: resetPulse,
                             onCharacterTransform: { position, yaw, pitch in
                                 playerWorldPosition = position
                                 playerWorldYaw = yaw
                                 playerCameraPitch = pitch
                             },
                             onStatusChange: { status, player, enemy, saber, force, dodge in
                                 missionStatus = status
                                 playerHealth = player
                                 enemyHealth = enemy
                                 saberCooldown = saber
                                 forceCooldown = force
                                 dodgeCooldown = dodge
                             })
                .ignoresSafeArea()

            CadeCharacterOverlay(movement: movement, playerPosition: playerWorldPosition,
                                 playerYaw: playerWorldYaw, cameraPitch: playerCameraPitch,
                                 jumpPulse: jumpPulse,
                                 attackPulse: attackPulse, forcePulse: forcePulse,
                                 dodgePulse: dodgePulse, reloadToken: characterImportRevision)
                .ignoresSafeArea()
                .allowsHitTesting(false)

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
            characterImportStatus = "CADE IMPORTED — LOADING MODEL + ANIMATIONS"
            characterImportRevision += 1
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
    let onCharacterTransform: (SIMD3<Float>, Float, Float) -> Void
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
        renderer?.onCharacterTransform = onCharacterTransform
        view.delegate = renderer
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.drag(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {
        context.coordinator.renderer?.onStatusUpdate = onStatusChange
        context.coordinator.renderer?.onCharacterTransform = onCharacterTransform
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


private struct CadeCharacterOverlay: UIViewRepresentable {
    let movement: CGSize
    let playerPosition: SIMD3<Float>
    let playerYaw: Float
    let cameraPitch: Float
    let jumpPulse: Int
    let attackPulse: Int
    let forcePulse: Int
    let dodgePulse: Int
    let reloadToken: Int

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.backgroundColor = .clear
        view.isOpaque = false
        view.layer.isOpaque = false
        view.scene = SCNScene()
        view.autoenablesDefaultLighting = true
        view.rendersContinuously = true
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling2X
        context.coordinator.view = view
        context.coordinator.loadCharacterIfNeeded()
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.view = uiView
        context.coordinator.update(movement: movement, playerPosition: playerPosition,
                                   playerYaw: playerYaw, cameraPitch: cameraPitch, jump: jumpPulse,
                                   attack: attackPulse, force: forcePulse,
                                   dodge: dodgePulse, reloadToken: reloadToken)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        weak var view: SCNView?
        private var loadedURL: URL?
        private var loadingURL: URL?
        private var players: [String: SCNAnimationPlayer] = [:]
        private var lastMovementState = ""
        private var lastJump = 0
        private var lastAttack = 0
        private var lastForce = 0
        private var lastDodge = 0
        private var lastReloadToken = -1
        private var actionGeneration = 0
        private var latestMovement = CGSize.zero
        private var actorNode: SCNNode?
        private var cameraNode: SCNNode?
        private var actionLockUntil: TimeInterval = 0

        func loadCharacterIfNeeded() {
            guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
                .appendingPathComponent("Characters", isDirectory: true),
                  let files = try? FileManager.default.contentsOfDirectory(at: folder,
                    includingPropertiesForKeys: [.contentModificationDateKey],
                    options: [.skipsHiddenFiles]) else { return }
            let candidates = files.filter { ["glb", "gltf"].contains($0.pathExtension.lowercased()) }
            let newest = candidates.max {
                let a = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let b = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return a < b
            }
            guard let url = newest, url != loadedURL, url != loadingURL else { return }
            loadingURL = url
            GLTFAsset.load(with: url, options: [:]) { [weak self] _, status, asset, error, _ in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.loadingURL = nil
                    guard status == .complete, let asset,
                          let view = self.view else {
                        print("[CADE] GLB load failed: \(error?.localizedDescription ?? "unknown error")")
                        return
                    }
                    let source = GLTFSCNSceneSource(asset: asset)
                    guard let importedScene = source.defaultScene else {
                        print("[CADE] GLB loaded but has no default scene")
                        return
                    }
                    var boundsMin = SCNVector3Zero
                    var boundsMax = SCNVector3Zero
                    importedScene.rootNode.getBoundingBoxMin(&boundsMin, max: &boundsMax)
                    let height = max(0.001, boundsMax.y - boundsMin.y)
                    let scale = 1.8 / height
                    let worldScene = SCNScene()
                    let actor = SCNNode()
                    let model = importedScene.rootNode
                    model.scale = SCNVector3(scale, scale, scale)
                    model.eulerAngles.y = .pi
                    model.position = SCNVector3(
                        -(boundsMin.x + boundsMax.x) * 0.5 * scale,
                        -boundsMin.y * scale,
                        -(boundsMin.z + boundsMax.z) * 0.5 * scale
                    )
                    actor.addChildNode(model)
                    worldScene.rootNode.addChildNode(actor)
                    self.actorNode = actor

                    let camera = SCNCamera()
                    camera.fieldOfView = 62
                    camera.projectionDirection = .vertical
                    let cameraNode = SCNNode()
                    cameraNode.camera = camera
                    cameraNode.position = SCNVector3(0, 2.1, 11)
                    cameraNode.look(at: SCNVector3(0, 2.1, 0))
                    worldScene.rootNode.addChildNode(cameraNode)
                    self.cameraNode = cameraNode
                    let ambient = SCNNode()
                    let ambientLight = SCNLight()
                    ambientLight.type = .ambient
                    ambientLight.intensity = 420
                    ambient.light = ambientLight
                    worldScene.rootNode.addChildNode(ambient)
                    let key = SCNNode()
                    let keyLight = SCNLight()
                    keyLight.type = .directional
                    keyLight.intensity = 900
                    keyLight.castsShadow = false
                    key.light = keyLight
                    key.eulerAngles = SCNVector3(-0.65, 0.45, 0)
                    worldScene.rootNode.addChildNode(key)
                    worldScene.background.contents = UIColor.clear
                    view.scene = worldScene
                    view.pointOfView = cameraNode
                    self.players.removeAll()
                    for clip in source.animations {
                        let keyName = clip.name.lowercased()
                        clip.animationPlayer.animation.repeatCount =
                            (keyName == "idle" || keyName == "walk" || keyName == "jog" || keyName == "sprint") ? CGFloat.infinity : 1
                        model.addAnimationPlayer(clip.animationPlayer, forKey: clip.name)
                        self.players[keyName] = clip.animationPlayer
                    }
                    self.loadedURL = url
                    print("[CADE] Loaded \(url.lastPathComponent): \(self.players.count) animation clips")
                    self.playFirst(matching: ["idle"])
                }
            }
        }

        func update(movement: CGSize, playerPosition: SIMD3<Float>, playerYaw: Float,
                    cameraPitch: Float, jump: Int, attack: Int, force: Int,
                    dodge: Int, reloadToken: Int) {
            latestMovement = movement
            actorNode?.position = SCNVector3(playerPosition.x, playerPosition.y, playerPosition.z)
            actorNode?.eulerAngles.y = playerYaw
            let target = SIMD3<Float>(playerPosition.x, playerPosition.y + 2.1, playerPosition.z)
            let distance: Float = 11
            let offset = SIMD3<Float>(sin(playerYaw) * cos(cameraPitch), sin(cameraPitch), cos(playerYaw) * cos(cameraPitch)) * distance
            cameraNode?.position = SCNVector3(target.x + offset.x, target.y + offset.y, target.z + offset.z)
            cameraNode?.look(at: SCNVector3(target.x, target.y, target.z))
            if reloadToken != lastReloadToken {
                lastReloadToken = reloadToken
                loadCharacterIfNeeded()
            }
            if jump != lastJump {
                lastJump = jump
                playFirst(matching: ["jump takeoff", "jump"])
                actionLockUntil = ProcessInfo.processInfo.systemUptime + 0.55
                returnToMovement(after: 0.55)
                return
            }
            if attack != lastAttack {
                lastAttack = attack
                playFirst(matching: ["sword combo a", "sword slash", "sword lunge"])
                actionLockUntil = ProcessInfo.processInfo.systemUptime + 0.85
                returnToMovement(after: 0.85)
                return
            }
            if force != lastForce {
                lastForce = force
                playFirst(matching: ["spell charge", "force"])
                actionLockUntil = ProcessInfo.processInfo.systemUptime + 0.75
                returnToMovement(after: 0.75)
                return
            }
            if dodge != lastDodge {
                lastDodge = dodge
                playFirst(matching: ["forward roll", "sword dash"])
                actionLockUntil = ProcessInfo.processInfo.systemUptime + 0.7
                returnToMovement(after: 0.7)
                return
            }
            if ProcessInfo.processInfo.systemUptime < actionLockUntil { return }
            let strength = min(1, hypot(movement.width, movement.height) / 38)
            let state = strength < 0.12 ? "idle" : (strength > 0.82 ? "sprint" : (strength > 0.38 ? "jog" : "walk"))
            if state != lastMovementState {
                lastMovementState = state
                playFirst(matching: [state])
            }
        }

        private func playFirst(matching names: [String]) {
            guard let match = names.first(where: { players[$0] != nil }),
                  let player = players[match] else { return }
            actionGeneration += 1
            for (name, other) in players where name != match {
                other.stop(withBlendOutDuration: 0.08)
            }
            player.play()
        }

        private func returnToMovement(after delay: Double) {
            let generation = actionGeneration
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.actionGeneration == generation else { return }
                let strength = min(1, hypot(self.latestMovement.width, self.latestMovement.height) / 38)
                let state = strength < 0.12 ? "idle" : (strength > 0.82 ? "sprint" : (strength > 0.38 ? "jog" : "walk"))
                self.lastMovementState = state
                self.playFirst(matching: [state])
            }
        }
    }
}
