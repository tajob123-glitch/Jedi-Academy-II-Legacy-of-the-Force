import Foundation
import QuartzCore
import Metal
import MetalKit
import ModelIO
import GameController
import simd

private struct Vertex {
    var position: SIMD3<Float>
    var color: SIMD4<Float>
}

private struct Uniforms {
    var viewProjection: simd_float4x4
}

private struct ModelUniforms {
    var viewProjection: simd_float4x4
    var modelMatrix: simd_float4x4
    var color: SIMD4<Float>
}

final class MetalRenderer: NSObject, MTKViewDelegate {
    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let modelPipeline: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState
    private var vertexBuffer: MTLBuffer
    private var vertexCount: Int
    private var actorBuffer: MTLBuffer
    private var importedPlayerMeshes: [MTKMesh] = []
    private var importedPlayerBoundsMin = SIMD3<Float>(repeating: 0)
    private var importedPlayerBoundsMax = SIMD3<Float>(repeating: 1.8)
    private var importedPlayerURL: URL?
    private var lastCharacterScanTime: CFTimeInterval = 0
    private var enemyPosition = SIMD3<Float>(0, 0, -7)
    private var enemyHealth: Float = 100
    private var playerHealth: Float = 100
    private var missionExtracted = false
    private var enemyAttackCooldown: Float = 0.8
    private var enemyAttackWindup: Float = 0
    private var playerAttackCooldown: Float = 0
    private var forceCooldown: Float = 0
    private var dodgeCooldown: Float = 0
    private var dodgeTimer: Float = 0
    private var dodgeDirection = SIMD3<Float>(0, 0, -1)
    private var lastDodgePulse = 0
    private var controllerDodgeWasPressed = false
    private var playerDamageFlash: Float = 0
    private var enemyStun: Float = 0
    private var yaw: Float = 0
    private var pitch: Float = -0.12
    private var cameraDistance: Float = 11
    private var playerPosition = SIMD3<Float>(0, 0, 8)
    private var movementInput = SIMD2<Float>(repeating: 0)
    private var verticalVelocity: Float = 0
    private var grounded = true
    private var lastFrameTime = CACurrentMediaTime()
    private var lastJumpPulse = 0
    private var lastAttackPulse = 0
    private var lastForcePulse = 0
    private var attackFlash = 0.0
    private var forceFlash = 0.0
    private var controllerJumpWasPressed = false
    private var controllerAttackWasPressed = false
    private var controllerForceWasPressed = false
    private var lastResetPulse = 0
    private let saveKey = "LegacyOfTheForce.RelaySave.v1"
    private var hasLoadedSave = false
    private var lastSaveTime = 0.0
    private var lastReportedStatus = ""
    private var lastStatusReportTime = 0.0
    var onStatusUpdate: ((String, Float, Float, Float, Float, Float) -> Void)?
    var onCharacterTransform: ((SIMD3<Float>, Float, Float) -> Void)?
    private var lastCharacterTransformReportTime: CFTimeInterval = 0

    init?(view: MTKView) {
        guard let device = view.device,
              let queue = device.makeCommandQueue(),
              let library = device.makeDefaultLibrary(),
              let vertex = library.makeFunction(name: "vertex_main"),
              let fragment = library.makeFunction(name: "fragment_main") else { return nil }
        self.device = device
        self.queue = queue

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        descriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat
        descriptor.depthAttachmentPixelFormat = view.depthStencilPixelFormat
        let vertexDescriptor = MTLVertexDescriptor()
        vertexDescriptor.attributes[0].format = .float3
        vertexDescriptor.attributes[0].offset = 0
        vertexDescriptor.attributes[0].bufferIndex = 0
        vertexDescriptor.attributes[1].format = .float4
        vertexDescriptor.attributes[1].offset = MemoryLayout<SIMD3<Float>>.stride
        vertexDescriptor.attributes[1].bufferIndex = 0
        vertexDescriptor.layouts[0].stride = MemoryLayout<Vertex>.stride
        descriptor.vertexDescriptor = vertexDescriptor
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        self.pipeline = pipeline

        let modelVertexDescriptor = MDLVertexDescriptor()
        modelVertexDescriptor.attributes[0] = MDLVertexAttribute(name: MDLVertexAttributePosition, format: .float3, offset: 0, bufferIndex: 0)
        modelVertexDescriptor.layouts[0] = MDLVertexBufferLayout(stride: MemoryLayout<SIMD3<Float>>.stride)
        let modelDescriptor = MTLRenderPipelineDescriptor()
        modelDescriptor.vertexFunction = library.makeFunction(name: "model_vertex_main")
        modelDescriptor.fragmentFunction = fragment
        modelDescriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat
        modelDescriptor.depthAttachmentPixelFormat = view.depthStencilPixelFormat
        modelDescriptor.vertexDescriptor = MTKMetalVertexDescriptorFromModelIO(modelVertexDescriptor)
        guard let modelPipeline = try? device.makeRenderPipelineState(descriptor: modelDescriptor) else { return nil }
        self.modelPipeline = modelPipeline

        let depth = MTLDepthStencilDescriptor()
        depth.depthCompareFunction = .less
        depth.isDepthWriteEnabled = true
        guard let depthState = device.makeDepthStencilState(descriptor: depth) else { return nil }
        self.depthState = depthState

        let vertices = Self.makeRelayArchitecture()
        self.vertexCount = vertices.count
        guard let buffer = device.makeBuffer(bytes: vertices,
                                             length: vertices.count * MemoryLayout<Vertex>.stride,
                                             options: .storageModeShared) else { return nil }
        self.vertexBuffer = buffer
        guard let actors = device.makeBuffer(length: 12000 * MemoryLayout<Vertex>.stride, options: .storageModeShared) else { return nil }
        self.actorBuffer = actors
        super.init()
    }

    func look(deltaX: Float, deltaY: Float) {
        yaw -= deltaX * 0.004
        pitch = min(0.55, max(-0.65, pitch + deltaY * 0.003))
    }

    func setMovement(x: Float, y: Float) {
        movementInput = SIMD2(max(-1, min(1, x)), max(-1, min(1, y)))
    }

    func setActionPulses(jump: Int, attack: Int, force: Int, dodge: Int = 0, reset: Int = 0) {
        if reset != lastResetPulse {
            lastResetPulse = reset
            playerPosition = SIMD3<Float>(0, 0, 8)
            enemyPosition = SIMD3<Float>(0, 0, -7)
            enemyHealth = 100
            playerHealth = 100
            missionExtracted = false
            lastReportedStatus = ""
            lastSaveTime = 0
            enemyAttackCooldown = 0.8
            enemyAttackWindup = 0
            playerAttackCooldown = 0
            forceCooldown = 0
            dodgeCooldown = 0
            dodgeTimer = 0
            lastDodgePulse = dodge
            playerDamageFlash = 0
            enemyStun = 0
            verticalVelocity = 0
            grounded = true
            UserDefaults.standard.removeObject(forKey: saveKey)
        }
        let missionEnded = playerHealth <= 0 || missionExtracted
        if jump != lastJumpPulse {
            lastJumpPulse = jump
            if !missionEnded && grounded { verticalVelocity = 6.2; grounded = false }
        }
        if attack != lastAttackPulse {
            lastAttackPulse = attack
            performSaberAttack()
        }
        if force != lastForcePulse {
            lastForcePulse = force
            performForcePush()
        }
        if dodge != lastDodgePulse {
            lastDodgePulse = dodge
            performDodge()
        }
    }

    private func performDodge() {
        guard playerHealth > 0, !missionExtracted, dodgeCooldown <= 0 else { return }
        let forward = SIMD3<Float>(-sin(yaw), 0, -cos(yaw))
        let right = SIMD3<Float>(cos(yaw), 0, -sin(yaw))
        let wish = right * movementInput.x + forward * -movementInput.y
        dodgeDirection = simd_length_squared(wish) > 0.05 ? simd_normalize(wish) : forward
        dodgeTimer = 0.38
        dodgeCooldown = 1.25
    }

    private func performSaberAttack() {
        guard playerHealth > 0, enemyHealth > 0, playerAttackCooldown <= 0 else { return }
        attackFlash = 0.22
        playerAttackCooldown = 0.42
        if canSaberHitEnemy() {
            enemyHealth = max(0, enemyHealth - 34)
            enemyStun = 0.7
        }
    }

    private func canSaberHitEnemy() -> Bool {
        let toEnemy = enemyPosition - playerPosition
        let distance = simd_length(toEnemy)
        guard distance > 0.001 && distance < 3.4 else { return false }
        let forward = SIMD3<Float>(-sin(yaw), 0, -cos(yaw))
        let direction = simd_normalize(SIMD3<Float>(toEnemy.x, 0, toEnemy.z))
        return simd_dot(forward, direction) > 0.2
    }

    private func performForcePush() {
        guard playerHealth > 0, enemyHealth > 0, forceCooldown <= 0 else { return }
        forceFlash = 0.45
        forceCooldown = 2.5
        let away = enemyPosition - playerPosition
        let distance = simd_length(away)
        if distance > 0.001 && distance < 8 {
            enemyPosition += simd_normalize(away) * 3.0
            enemyPosition.x = min(10.2, max(-10.2, enemyPosition.x))
            enemyPosition.z = min(23.0, max(-23.0, enemyPosition.z))
            enemyStun = 1.1
            enemyHealth = max(0, enemyHealth - 18)
        }
    }

    private func updateSimulation() {
        if !hasLoadedSave {
            hasLoadedSave = true
            if let saved = UserDefaults.standard.dictionary(forKey: saveKey),
               let px = saved["px"] as? Double, let py = saved["py"] as? Double,
               let pz = saved["pz"] as? Double, let ex = saved["ex"] as? Double,
               let ey = saved["ey"] as? Double, let ez = saved["ez"] as? Double,
               let health = saved["enemyHealth"] as? Double {
                playerHealth = Float(saved["playerHealth"] as? Double ?? 100)
                playerPosition = SIMD3(Float(px), Float(py), Float(pz))
                enemyPosition = SIMD3(Float(ex), Float(ey), Float(ez))
                enemyHealth = Float(health)
                missionExtracted = saved["missionExtracted"] as? Bool ?? false
            }
        }
        let now = CACurrentMediaTime()
        let dt = Float(min(0.05, max(0, now - lastFrameTime)))
        lastFrameTime = now

        // Keep all encounter motion inside the relay's walkable floor footprint.
        // Side platforms are raised scenery until dedicated stair/platform collision is added.
        playerPosition.x = min(10.2, max(-10.2, playerPosition.x))
        playerPosition.z = min(23.0, max(-23.0, playerPosition.z))
        enemyPosition.x = min(10.2, max(-10.2, enemyPosition.x))
        enemyPosition.z = min(23.0, max(-23.0, enemyPosition.z))
        let forward = SIMD3<Float>(-sin(yaw), 0, -cos(yaw))
        let right = SIMD3<Float>(cos(yaw), 0, -sin(yaw))
        var input = movementInput
        if let pad = GCController.controllers().first?.extendedGamepad {
            let stick = pad.leftThumbstick
            input = SIMD2<Float>(stick.xAxis.value, -stick.yAxis.value)

            // The right stick independently orbits the third-person camera.
            // Apply a small dead zone so resting controller drift cannot move the view.
            let lookStick = pad.rightThumbstick
            let lookX = abs(lookStick.xAxis.value) > 0.12 ? lookStick.xAxis.value : 0
            let lookY = abs(lookStick.yAxis.value) > 0.12 ? lookStick.yAxis.value : 0
            yaw -= lookX * 2.2 * dt
            pitch = min(0.55, max(-0.65, pitch + lookY * 1.7 * dt))

            let jumpPressed = pad.buttonA.isPressed
            let missionEnded = playerHealth <= 0 || missionExtracted
            if jumpPressed && !controllerJumpWasPressed && grounded && !missionEnded { verticalVelocity = 6.2; grounded = false }
            controllerJumpWasPressed = jumpPressed
            let attackPressed = pad.buttonX.isPressed
            if attackPressed && !controllerAttackWasPressed { performSaberAttack() }
            controllerAttackWasPressed = attackPressed
            let forcePressed = pad.buttonY.isPressed
            if forcePressed && !controllerForceWasPressed { performForcePush() }
            controllerForceWasPressed = forcePressed
            let dodgePressed = pad.buttonB.isPressed
            if dodgePressed && !controllerDodgeWasPressed { performDodge() }
            controllerDodgeWasPressed = dodgePressed
        }
        let terminal = playerHealth <= 0 || missionExtracted
        let wish = right * input.x + forward * -input.y
        if !terminal && dodgeTimer > 0 {
            playerPosition += dodgeDirection * (10.5 * dt)
            dodgeTimer = max(0, dodgeTimer - dt)
        } else if !terminal && simd_length_squared(wish) > 0.001 {
            let inputStrength = min(1, simd_length(input))
            let sprinting = inputStrength > 0.82
            let moveSpeed: Float = sprinting ? 6.4 : 4.0
            playerPosition += simd_normalize(wish) * (moveSpeed * dt)
            playerPosition.x = min(10.2, max(-10.2, playerPosition.x))
            playerPosition.z = min(23.0, max(-23.0, playerPosition.z))
        }
        if enemyHealth > 0 && playerHealth > 0 {
            enemyAttackCooldown = max(0, enemyAttackCooldown - dt)
            enemyStun = max(0, enemyStun - dt)
            let toPlayer = playerPosition - enemyPosition
            let distance = simd_length(toPlayer)
            if enemyStun <= 0 && distance > 1.65 && distance < 30 {
                enemyPosition += simd_normalize(toPlayer) * (1.35 * dt)
                enemyPosition.x = min(10.2, max(-10.2, enemyPosition.x))
                enemyPosition.z = min(23.0, max(-23.0, enemyPosition.z))
            }
            if enemyStun > 0 {
                enemyAttackWindup = 0
            } else if distance <= 2.05 && enemyAttackCooldown <= 0 && playerHealth > 0 && enemyAttackWindup <= 0 {
                // Telegraph the strike so the player has a readable reaction window.
                enemyAttackWindup = 0.42
            }
            if enemyAttackWindup > 0 {
                enemyAttackWindup = max(0, enemyAttackWindup - dt)
                if enemyAttackWindup <= 0 {
                    // Every completed swing enters recovery, including dodged or out-of-range swings.
                    if distance <= 2.35 && enemyStun <= 0 && playerHealth > 0 && dodgeTimer <= 0 {
                        playerHealth = max(0, playerHealth - 12)
                        playerDamageFlash = 0.32
                    }
                    enemyAttackCooldown = 1.15
                }
            }
        }
        if enemyHealth <= 0 && playerHealth > 0 && !missionExtracted && playerPosition.z <= -21.5 && abs(playerPosition.x) <= 1.6 {
            missionExtracted = true
        }
        if !grounded {
            verticalVelocity -= 17.0 * dt
            playerPosition.y += verticalVelocity * dt
            if playerPosition.y <= 0 {
                playerPosition.y = 0
                verticalVelocity = 0
                grounded = true
            }
        }
        playerAttackCooldown = max(0, playerAttackCooldown - dt)
        forceCooldown = max(0, forceCooldown - dt)
        dodgeCooldown = max(0, dodgeCooldown - dt)
        attackFlash = max(0, attackFlash - Double(dt))
        forceFlash = max(0, forceFlash - Double(dt))
        playerDamageFlash = max(0, playerDamageFlash - dt)
        if playerHealth <= 0 {
            movementInput = .zero
        }
        let status = missionExtracted ? "MISSION COMPLETE" : (playerHealth <= 0 ? "YOU WERE DEFEATED" : (enemyHealth <= 0 ? "REACH THE EXTRACTION POINT" : (dodgeTimer > 0 ? "EVADING" : (enemyAttackWindup > 0 ? "INCOMING STRIKE — DODGE" : (dodgeCooldown <= 0.02 ? "DODGE READY" : (forceCooldown <= 0.02 ? "FORCE PUSH READY" : "ENGAGE THE RELAY GUARD"))))))
        if status != lastReportedStatus || now - lastStatusReportTime >= 0.15 {
            lastReportedStatus = status
            lastStatusReportTime = now
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.onStatusUpdate?(status, self.playerHealth, self.enemyHealth, self.playerAttackCooldown, self.forceCooldown, self.dodgeCooldown)
            }
        }
        if now - lastSaveTime >= 1.0 {
            lastSaveTime = now
            UserDefaults.standard.set([
                "px": Double(playerPosition.x), "py": Double(playerPosition.y), "pz": Double(playerPosition.z),
                "ex": Double(enemyPosition.x), "ey": Double(enemyPosition.y), "ez": Double(enemyPosition.z),
                "enemyHealth": Double(enemyHealth), "playerHealth": Double(playerHealth), "missionExtracted": missionExtracted
            ], forKey: saveKey)
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let pass = view.currentRenderPassDescriptor,
              let command = queue.makeCommandBuffer(),
              let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }

        updateSimulation()
        let transformNow = CACurrentMediaTime()
        if transformNow - lastCharacterTransformReportTime >= 1.0 / 30.0 {
            lastCharacterTransformReportTime = transformNow
            onCharacterTransform?(playerPosition, yaw, pitch)
        }
        let aspect = Float(view.drawableSize.width / max(view.drawableSize.height, 1))
        let projection = Self.perspective(fov: 62 * .pi / 180, aspect: aspect, near: 0.1, far: 180)
        let target = playerPosition + SIMD3<Float>(0, 2.1, 0)
        let offset = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * cameraDistance
        let viewMatrix = Self.lookAt(eye: target + offset, center: target, up: SIMD3<Float>(0, 1, 0))
        var uniforms = Uniforms(viewProjection: projection * viewMatrix)

        encoder.setRenderPipelineState(pipeline)
        encoder.setDepthStencilState(depthState)
        encoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: vertexCount)
        loadImportedPlayerIfNeeded()
        if !importedPlayerMeshes.isEmpty {
            drawImportedPlayer(encoder: encoder, viewProjection: uniforms.viewProjection)
        }
        let actors = Self.makeActorGeometry(player: playerPosition, enemy: enemyPosition, enemyAlive: enemyHealth > 0, enemyStunned: enemyStun > 0, enemyHealth: enemyHealth, playerHealth: playerHealth, playerHurt: playerDamageFlash > 0, enemyWindup: enemyAttackWindup > 0, extractionAvailable: enemyHealth <= 0 && !missionExtracted, includePlayer: false)
        if !actors.isEmpty && actors.count * MemoryLayout<Vertex>.stride <= actorBuffer.length {
            actors.withUnsafeBytes { rawBuffer in
                if let baseAddress = rawBuffer.baseAddress { memcpy(actorBuffer.contents(), baseAddress, rawBuffer.count) }
            }
            encoder.setVertexBuffer(actorBuffer, offset: 0, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: actors.count)
        }
        encoder.endEncoding()
        command.present(drawable)
        command.commit()
    }


    // Smooth articulated silhouettes provide visible combatants without block-shaped props.
    private static func makeActorGeometry(player: SIMD3<Float>, enemy: SIMD3<Float>,
                                          enemyAlive: Bool, enemyStunned: Bool,
                                          enemyHealth: Float, playerHealth: Float, playerHurt: Bool, enemyWindup: Bool, extractionAvailable: Bool, includePlayer: Bool) -> [Vertex] {
        var out: [Vertex] = []
        func ellipsoid(_ center: SIMD3<Float>, _ scale: SIMD3<Float>, _ color: SIMD4<Float>) {
            let rings = 8, segments = 12
            for r in 0..<rings {
                let v0 = -Float.pi / 2 + Float(r) * .pi / Float(rings)
                let v1 = -Float.pi / 2 + Float(r + 1) * .pi / Float(rings)
                for i in 0..<segments {
                    let a0 = Float(i) * 2 * .pi / Float(segments)
                    let a1 = Float(i + 1) * 2 * .pi / Float(segments)
                    func p(_ v: Float, _ a: Float) -> SIMD3<Float> {
                        center + SIMD3(cos(v) * cos(a) * scale.x, sin(v) * scale.y, cos(v) * sin(a) * scale.z)
                    }
                    let p0=p(v0,a0), p1=p(v0,a1), p2=p(v1,a1), p3=p(v1,a0)
                    out += [Vertex(position:p0,color:color), Vertex(position:p1,color:color), Vertex(position:p2,color:color),
                            Vertex(position:p0,color:color), Vertex(position:p2,color:color), Vertex(position:p3,color:color)]
                }
            }
        }
        func floorRing(_ center: SIMD3<Float>, outer: Float, inner: Float, color: SIMD4<Float>) {
            let segments = 48
            for i in 0..<segments {
                let a0 = Float(i) * 2 * .pi / Float(segments)
                let a1 = Float(i + 1) * 2 * .pi / Float(segments)
                let p0 = center + SIMD3(cos(a0) * outer, 0, sin(a0) * outer)
                let p1 = center + SIMD3(cos(a1) * outer, 0, sin(a1) * outer)
                let q0 = center + SIMD3(cos(a0) * inner, 0, sin(a0) * inner)
                let q1 = center + SIMD3(cos(a1) * inner, 0, sin(a1) * inner)
                out += [Vertex(position: p0, color: color), Vertex(position: p1, color: color), Vertex(position: q1, color: color),
                        Vertex(position: p0, color: color), Vertex(position: q1, color: color), Vertex(position: q0, color: color)]
            }
        }
        func humanoid(_ root: SIMD3<Float>, hostile: Bool, health: Float, stunned: Bool) {
            let cloth = hostile ? SIMD4<Float>(0.34,0.075,0.055,1) : SIMD4<Float>(0.16,0.23,0.31,1)
            let armor = hostile ? SIMD4<Float>(0.16,0.12,0.12,1) : SIMD4<Float>(0.42,0.48,0.53,1)
            let skin = SIMD4<Float>(0.58,0.39,0.29,1)
            ellipsoid(root + SIMD3(0,0.48,0), SIMD3(0.25,0.43,0.16), cloth)
            ellipsoid(root + SIMD3(0,1.04,0), SIMD3(0.19,0.23,0.18), skin)
            ellipsoid(root + SIMD3(0,0.12,0), SIMD3(0.28,0.13,0.19), armor)
            ellipsoid(root + SIMD3(-0.31,0.5,0), SIMD3(0.11,0.34,0.12), cloth)
            ellipsoid(root + SIMD3(0.31,0.5,0), SIMD3(0.11,0.34,0.12), cloth)
            ellipsoid(root + SIMD3(-0.12,0.05,0), SIMD3(0.12,0.29,0.13), armor)
            ellipsoid(root + SIMD3(0.12,0.05,0), SIMD3(0.12,0.29,0.13), armor)
            let blade = hostile ? SIMD4<Float>(1,0.12,0.055,1) : SIMD4<Float>(0.12,0.78,1,1)
            ellipsoid(root + SIMD3(0.43,0.43,-0.08), SIMD3(0.045,0.08,0.045), armor)
            ellipsoid(root + SIMD3(0.46,0.95,-0.08), SIMD3(0.035,0.62,0.035), blade)
            if hostile { ellipsoid(root + SIMD3(0,1.42,0), SIMD3(0.38 * max(0,health/100),0.035,0.035), SIMD4(0.9,0.12,0.08,1)) }
            if stunned { ellipsoid(root + SIMD3(0,1.52,0), SIMD3(0.12,0.06,0.12), SIMD4(0.2,0.8,1,1)) }
        }
        if includePlayer {
            humanoid(player, hostile: false, health: playerHealth, stunned: playerHurt)
            if playerHealth < 100 {
                let barWidth = 0.38 * max(0, playerHealth / 100)
                ellipsoid(player + SIMD3(0, 1.42, 0), SIMD3(barWidth, 0.035, 0.035), SIMD4(0.12, 0.78, 1, 1))
            }
        }
        if enemyAlive {
            humanoid(enemy, hostile: true, health: enemyHealth, stunned: enemyStunned)
            if enemyWindup {
                // Bright warning marker above the guard during the strike wind-up.
                ellipsoid(enemy + SIMD3(0, 1.78, 0), SIMD3(0.19, 0.09, 0.19), SIMD4(1, 0.22, 0.06, 1))
            }
        }
        if extractionAvailable {
            // Cyan beacon marks the extraction point after the guard is defeated.
            floorRing(SIMD3(0, 0.055, -21.5), outer: 1.65, inner: 1.38, color: SIMD4(0.04, 0.62, 0.82, 1))
            ellipsoid(SIMD3(0, 1.55, -21.5), SIMD3(0.16, 1.25, 0.16), SIMD4(0.08, 0.78, 1.0, 1))
            ellipsoid(SIMD3(0, 2.9, -21.5), SIMD3(0.42, 0.12, 0.42), SIMD4(0.18, 0.9, 1.0, 1))
        }
        return out
    }


    private func loadImportedPlayerIfNeeded() {
        let now = CACurrentMediaTime()
        guard now - lastCharacterScanTime >= 1.0 else { return }
        lastCharacterScanTime = now

        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let folder = documents.appendingPathComponent("Characters", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        let supported = files.filter { ["usdz", "usd", "obj", "dae", "stl", "ply"].contains($0.pathExtension.lowercased()) }
        let newest = supported.max {
            let first = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let second = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return first < second
        }
        guard let url = newest, url != importedPlayerURL else { return }

        do {
            let allocator = MTKMeshBufferAllocator(device: device)
            let descriptor = MDLVertexDescriptor()
            descriptor.attributes[0] = MDLVertexAttribute(
                name: MDLVertexAttributePosition,
                format: .float3,
                offset: 0,
                bufferIndex: 0
            )
            descriptor.layouts[0] = MDLVertexBufferLayout(stride: MemoryLayout<SIMD3<Float>>.stride)
            let asset = MDLAsset(url: url, vertexDescriptor: descriptor, bufferAllocator: allocator)
            let sourceMeshes = asset.childObjects(of: MDLMesh.self).compactMap { $0 as? MDLMesh }
            guard !sourceMeshes.isEmpty else { return }

            let meshes = try sourceMeshes.map { try MTKMesh(mesh: $0, device: device) }
            var minimum = SIMD3<Float>(repeating: Float.greatestFiniteMagnitude)
            var maximum = SIMD3<Float>(repeating: -Float.greatestFiniteMagnitude)
            for mesh in sourceMeshes {
                let bounds = mesh.boundingBox
                minimum = simd_min(minimum, bounds.minBounds)
                maximum = simd_max(maximum, bounds.maxBounds)
            }
            guard maximum.y > minimum.y else { return }
            importedPlayerMeshes = meshes
            importedPlayerBoundsMin = minimum
            importedPlayerBoundsMax = maximum
            importedPlayerURL = url
        } catch {
            importedPlayerMeshes = []
            importedPlayerURL = nil
        }
    }

    private func drawImportedPlayer(encoder: MTLRenderCommandEncoder, viewProjection: simd_float4x4) {
        let height = max(0.001, importedPlayerBoundsMax.y - importedPlayerBoundsMin.y)
        let scale = 1.8 / height
        let centerX = (importedPlayerBoundsMin.x + importedPlayerBoundsMax.x) * 0.5
        let centerZ = (importedPlayerBoundsMin.z + importedPlayerBoundsMax.z) * 0.5
        let modelMatrix = simd_float4x4(columns: (
            SIMD4<Float>(scale, 0, 0, 0),
            SIMD4<Float>(0, scale, 0, 0),
            SIMD4<Float>(0, 0, scale, 0),
            SIMD4<Float>(
                playerPosition.x - centerX * scale,
                playerPosition.y - importedPlayerBoundsMin.y * scale,
                playerPosition.z - centerZ * scale,
                1
            )
        ))
        var uniforms = ModelUniforms(
            viewProjection: viewProjection,
            modelMatrix: modelMatrix,
            color: SIMD4<Float>(0.82, 0.88, 0.96, 1)
        )
        encoder.setRenderPipelineState(modelPipeline)
        encoder.setDepthStencilState(depthState)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<ModelUniforms>.stride, index: 1)

        for mesh in importedPlayerMeshes {
            for (index, vertexBuffer) in mesh.vertexBuffers.enumerated() {
                encoder.setVertexBuffer(vertexBuffer.buffer, offset: vertexBuffer.offset, index: index)
            }
            for submesh in mesh.submeshes {
                encoder.drawIndexedPrimitives(
                    type: submesh.primitiveType,
                    indexCount: submesh.indexCount,
                    indexType: submesh.indexType,
                    indexBuffer: submesh.indexBuffer.buffer,
                    indexBufferOffset: submesh.indexBuffer.offset
                )
            }
        }
    }

    private static func makeRelayArchitecture() -> [Vertex] {
        var out: [Vertex] = []
        let steel = SIMD4<Float>(0.18, 0.27, 0.34, 1)
        let darkSteel = SIMD4<Float>(0.075, 0.12, 0.17, 1)
        let litSteel = SIMD4<Float>(0.34, 0.43, 0.48, 1)
        let amber = SIMD4<Float>(0.95, 0.43, 0.12, 1)
        let cyan = SIMD4<Float>(0.08, 0.62, 0.78, 1)

        func tri(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ color: SIMD4<Float>) {
            out += [Vertex(position: a, color: color), Vertex(position: b, color: color), Vertex(position: c, color: color)]
        }
        func quad(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>, _ d: SIMD3<Float>, _ color: SIMD4<Float>) {
            tri(a, b, c, color); tri(a, c, d, color)
        }
        func beam(_ a: SIMD3<Float>, _ b: SIMD3<Float>, width: Float, color: SIMD4<Float>) {
            let direction = simd_normalize(b - a)
            let side = simd_normalize(simd_cross(direction, SIMD3<Float>(0, 0, 1))) * width
            let up = SIMD3<Float>(0, width, 0)
            let p0 = a - side, p1 = a + side, p2 = b + side, p3 = b - side
            quad(p0, p1, p2, p3, color)
            quad(p0, p3, p3 - up, p0 - up, darkSteel)
            quad(p1, p1 + up, p2 + up, p2, litSteel)
        }

        // Continuous deck and inset service lanes.
        quad(SIMD3(-14, 0, -25), SIMD3(14, 0, -25), SIMD3(14, 0, 25), SIMD3(-14, 0, 25), darkSteel)
        for z in stride(from: -22.0 as Float, through: 22.0, by: 4.0) {
            quad(SIMD3(-13.8, 0.015, z), SIMD3(13.8, 0.015, z + 0.055),
                 SIMD3(13.8, 0.015, z + 0.12), SIMD3(-13.8, 0.015, z + 0.065), steel)
        }
        quad(SIMD3(-2.8, 0.025, -24), SIMD3(2.8, 0.025, -24), SIMD3(2.8, 0.025, 24), SIMD3(-2.8, 0.025, 24), steel)

        // Tall angled bulkheads form an enclosed relay hall, not primitive block props.
        quad(SIMD3(-14, 0, -25), SIMD3(-11.5, 5.5, -25), SIMD3(-11.5, 5.5, 25), SIMD3(-14, 0, 25), darkSteel)
        quad(SIMD3(14, 0, 25), SIMD3(11.5, 5.5, 25), SIMD3(11.5, 5.5, -25), SIMD3(14, 0, -25), darkSteel)
        quad(SIMD3(-11.5, 5.5, -25), SIMD3(-14, 0, -25), SIMD3(-14, 0, 25), SIMD3(-11.5, 5.5, 25), steel)
        quad(SIMD3(11.5, 5.5, 25), SIMD3(14, 0, 25), SIMD3(14, 0, -25), SIMD3(11.5, 5.5, -25), steel)

        // Repeating structural ribs, overhead conduits and suspended luminaires.
        for z in stride(from: -20.0 as Float, through: 20.0, by: 8.0) {
            beam(SIMD3(-11.3, 0.2, z), SIMD3(-11.3, 7.0, z + 1.1), width: 0.22, color: litSteel)
            beam(SIMD3(11.3, 0.2, z), SIMD3(11.3, 7.0, z + 1.1), width: 0.22, color: litSteel)
            beam(SIMD3(-11.3, 7.0, z + 1.1), SIMD3(11.3, 7.0, z + 1.1), width: 0.24, color: steel)
            quad(SIMD3(-8, 6.35, z), SIMD3(8, 6.35, z), SIMD3(8, 6.43, z + 0.15), SIMD3(-8, 6.43, z + 0.15), cyan)
        }
        // Raised side walkways and grated maintenance platforms.
        for sideSign in [-1.0 as Float, 1.0] {
            let x = sideSign * 8.6
            quad(SIMD3(x - 1.2, 2.3, -23), SIMD3(x + 1.2, 2.3, -23), SIMD3(x + 1.2, 2.3, 23), SIMD3(x - 1.2, 2.3, 23), steel)
            beam(SIMD3(x - 1.1, 2.3, -23), SIMD3(x - 1.1, 3.3, -23), width: 0.08, color: litSteel)
            beam(SIMD3(x + 1.1, 2.3, -23), SIMD3(x + 1.1, 3.3, -23), width: 0.08, color: litSteel)
            for z in stride(from: -21.0 as Float, through: 21.0, by: 3.0) {
                quad(SIMD3(x - 1.0, 2.32, z), SIMD3(x + 1.0, 2.32, z),
                     SIMD3(x + 1.0, 2.35, z + 0.045), SIMD3(x - 1.0, 2.35, z + 0.045), darkSteel)
            }
        }
        // Far relay aperture and illuminated concentric transmission rings.
        for radius in [4.8 as Float, 4.55, 4.3] {
            let segments = 48
            for i in 0..<segments {
                let a0 = Float(i) * 2 * .pi / Float(segments)
                let a1 = Float(i + 1) * 2 * .pi / Float(segments)
                let p0 = SIMD3(cos(a0) * radius, 3.1 + sin(a0) * radius, -24.5)
                let p1 = SIMD3(cos(a1) * radius, 3.1 + sin(a1) * radius, -24.5)
                let q0 = SIMD3(cos(a0) * (radius - 0.12), 3.1 + sin(a0) * (radius - 0.12), -24.5)
                let q1 = SIMD3(cos(a1) * (radius - 0.12), 3.1 + sin(a1) * (radius - 0.12), -24.5)
                quad(p0, p1, q1, q0, radius > 4.6 ? amber : cyan)
            }
        }
        // Forward console plinths and angled illuminated control faces.
        for x in [-5.2 as Float, 5.2] {
            quad(SIMD3(x - 1.6, 0.1, -15), SIMD3(x + 1.6, 0.1, -15), SIMD3(x + 1.2, 1.45, -13), SIMD3(x - 1.2, 1.45, -13), darkSteel)
            quad(SIMD3(x - 1.1, 1.46, -13.2), SIMD3(x + 1.1, 1.46, -13.2), SIMD3(x + 0.9, 1.9, -12.9), SIMD3(x - 0.9, 1.9, -12.9), amber)
        }
        return out
    }

    private static func perspective(fov: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
        let y = 1 / tan(fov * 0.5)
        let x = y / aspect
        let z = far / (near - far)
        return simd_float4x4(columns: (
            SIMD4(x, 0, 0, 0), SIMD4(0, y, 0, 0),
            SIMD4(0, 0, z, -1), SIMD4(0, 0, near * z, 0)
        ))
    }

    private static func lookAt(eye: SIMD3<Float>, center: SIMD3<Float>, up: SIMD3<Float>) -> simd_float4x4 {
        let z = simd_normalize(eye - center)
        let x = simd_normalize(simd_cross(up, z))
        let y = simd_cross(z, x)
        return simd_float4x4(columns: (
            SIMD4(x.x, y.x, z.x, 0), SIMD4(x.y, y.y, z.y, 0),
            SIMD4(x.z, y.z, z.z, 0),
            SIMD4(-simd_dot(x, eye), -simd_dot(y, eye), -simd_dot(z, eye), 1)
        ))
    }
}


// MARK: - Skeletal animation sampling

/// A local-space transform for one joint at a sampled animation time.
struct JointTransform {
    var translation: SIMD3<Float> = .zero
    var rotation = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 1, 0))
    var scale = SIMD3<Float>(repeating: 1)

    static func interpolate(_ a: JointTransform, _ b: JointTransform, t: Float) -> JointTransform {
        let amount = min(1, max(0, t))
        return JointTransform(
            translation: a.translation + (b.translation - a.translation) * amount,
            rotation: simd_slerp(a.rotation, b.rotation, amount),
            scale: a.scale + (b.scale - a.scale) * amount
        )
    }

    var matrix: simd_float4x4 {
        var result = simd_float4x4(rotation)
        result.columns.0 *= scale.x
        result.columns.1 *= scale.y
        result.columns.2 *= scale.z
        result.columns.3 = SIMD4(translation.x, translation.y, translation.z, 1)
        return result
    }
}

struct JointKeyframe {
    let time: Float
    let transform: JointTransform
}

struct JointAnimationTrack {
    let jointIndex: Int
    let keyframes: [JointKeyframe]

    func sample(at time: Float) -> JointTransform? {
        guard !keyframes.isEmpty else { return nil }
        if keyframes.count == 1 || time <= keyframes[0].time { return keyframes[0].transform }
        guard let upper = keyframes.firstIndex(where: { $0.time >= time }) else {
            return keyframes[keyframes.count - 1].transform
        }
        let lower = upper - 1
        let a = keyframes[lower]
        let b = keyframes[upper]
        let span = b.time - a.time
        let blend = span > 0.00001 ? (time - a.time) / span : 0
        return JointTransform.interpolate(a.transform, b.transform, t: blend)
    }
}

struct SkeletalAnimationClip {
    let name: String
    let duration: Float
    let tracks: [JointAnimationTrack]

    func sampleTime(_ time: Float, looping: Bool) -> Float {
        guard duration > 0.00001 else { return 0 }
        if looping {
            let wrapped = time.truncatingRemainder(dividingBy: duration)
            return wrapped >= 0 ? wrapped : wrapped + duration
        }
        return min(duration, max(0, time))
    }
}

struct SkeletonJoint {
    /// Parent index, or -1 for a root joint. Parent joints must precede children.
    let parentIndex: Int
    /// Authored local-space rest transform from the source rig.
    let bindTransform: JointTransform
    /// Inverse of this joint's global bind-pose matrix.
    let inverseBindMatrix: simd_float4x4
}

enum SkeletalPoseSampler {
    /// Samples one local-space transform per joint, preserving authored rest poses
    /// for joints that have no channel in the selected clip.
    static func localPose(clip: SkeletalAnimationClip,
                          skeleton: [SkeletonJoint],
                          time: Float,
                          looping: Bool) -> [JointTransform] {
        let sampleTime = clip.sampleTime(time, looping: looping)
        var local = skeleton.map { $0.bindTransform }
        for track in clip.tracks where track.jointIndex >= 0 && track.jointIndex < skeleton.count {
            if let transform = track.sample(at: sampleTime) {
                local[track.jointIndex] = transform
            }
        }
        return local
    }

    /// Returns skinning matrices in skeleton order: global animated transform * inverse bind.
    static func skinningPalette(clip: SkeletalAnimationClip,
                                skeleton: [SkeletonJoint],
                                time: Float,
                                looping: Bool) -> [simd_float4x4] {
        skinningPalette(localPose: localPose(clip: clip, skeleton: skeleton, time: time, looping: looping),
                        skeleton: skeleton)
    }

    /// Builds a palette from a blended local pose.
    static func skinningPalette(localPose: [JointTransform],
                                skeleton: [SkeletonJoint]) -> [simd_float4x4] {
        guard localPose.count == skeleton.count else { return [] }
        var global = Array(repeating: matrix_identity_float4x4, count: skeleton.count)
        var palette = Array(repeating: matrix_identity_float4x4, count: skeleton.count)
        for index in skeleton.indices {
            let parent = skeleton[index].parentIndex
            if parent >= 0 && parent < index {
                global[index] = global[parent] * localPose[index].matrix
            } else {
                global[index] = localPose[index].matrix
            }
            palette[index] = global[index] * skeleton[index].inverseBindMatrix
        }
        return palette
    }

    /// Metal shader currently reserves 96 joint matrices per draw.
    static func isSupportedByCurrentShader(skeleton: [SkeletonJoint]) -> Bool {
        !skeleton.isEmpty && skeleton.count <= 96 &&
        skeleton.enumerated().allSatisfy { index, joint in
            joint.parentIndex == -1 || (joint.parentIndex >= 0 && joint.parentIndex < index)
        }
    }
}


// MARK: - Character animation state and transitions

/// Semantic animation states expected from a character asset. The importer maps
/// source clip names to these states without changing the source skeleton.
enum CharacterAnimationState: String, CaseIterable {
    case idle
    case walk
    case run
    case jump
    case attack
    case hit
    case defeat

    var loopsByDefault: Bool {
        switch self {
        case .idle, .walk, .run: return true
        case .jump, .attack, .hit, .defeat: return false
        }
    }
}

/// Small clip player with cross-fades. It deliberately operates on local joint
/// transforms so clips can be blended before hierarchy evaluation and skinning.
struct CharacterAnimationController {
    private(set) var state: CharacterAnimationState = .idle
    private(set) var previousState: CharacterAnimationState?
    private(set) var playbackTime: Float = 0
    private(set) var previousPlaybackTime: Float = 0
    private(set) var blendElapsed: Float = 0
    private(set) var blendDuration: Float = 0
    private(set) var looping = true
    private(set) var previousLooping = true

    mutating func play(_ nextState: CharacterAnimationState,
                       fadeDuration: Float = 0.18,
                       looping overrideLooping: Bool? = nil) {
        guard nextState != state else { return }
        previousState = state
        previousPlaybackTime = playbackTime
        previousLooping = looping
        state = nextState
        playbackTime = 0
        looping = overrideLooping ?? nextState.loopsByDefault
        blendElapsed = 0
        blendDuration = max(0, fadeDuration)
        if blendDuration <= 0 {
            previousState = nil
        }
    }

    mutating func advance(deltaTime: Float) {
        let step = max(0, min(deltaTime, 0.1))
        playbackTime += step
        if previousState != nil {
            previousPlaybackTime += step
            blendElapsed = min(blendDuration, blendElapsed + step)
            if blendElapsed >= blendDuration {
                previousState = nil
            }
        }
    }

    func skinningPalette(clips: [CharacterAnimationState: SkeletalAnimationClip],
                         skeleton: [SkeletonJoint]) -> [simd_float4x4]? {
        guard let currentClip = clips[state] else { return nil }
        let currentPose = SkeletalPoseSampler.localPose(
            clip: currentClip, skeleton: skeleton, time: playbackTime, looping: looping
        )
        var blendedPose = currentPose

        if let oldState = previousState,
           let oldClip = clips[oldState],
           blendDuration > 0 {
            let oldPose = SkeletalPoseSampler.localPose(
                clip: oldClip, skeleton: skeleton,
                time: previousPlaybackTime, looping: previousLooping
            )
            let amount = min(1, max(0, blendElapsed / blendDuration))
            blendedPose = oldPose.indices.map {
                JointTransform.interpolate(oldPose[$0], currentPose[$0], t: amount)
            }
        }
        return SkeletalPoseSampler.skinningPalette(localPose: blendedPose, skeleton: skeleton)
    }
}

/// Loads authored USD/USDZ meshes through Model I/O. Production characters must
/// retain their source skeletons and animation clips; this static mesh path is
/// intended for environment modules and props.
enum MetalAssetLibrary {
    /// Loads converted USD/USDZ character meshes from the app bundle or Documents/Characters.
    /// Native Jedi Academy PK3/GLM files require conversion before Model I/O can read them. OBJ is supported as a static-mesh fallback.
    static func loadCharacterMeshes(named resource: String, device: MTLDevice) throws -> [MTKMesh] {
        var candidates: [URL] = []
        for ext in ["usdz", "usd", "obj"] {
            if let bundled = Bundle.main.url(forResource: resource, withExtension: ext) {
                candidates.append(bundled)
            }
        }
        if let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let folder = documents.appendingPathComponent("Characters", isDirectory: true)
            for ext in ["usdz", "usd", "obj"] {
                let candidate = folder.appendingPathComponent(resource).appendingPathExtension(ext)
                if FileManager.default.fileExists(atPath: candidate.path) { candidates.append(candidate) }
            }
        }
        guard let url = candidates.first else { throw AssetError.missingResource(resource) }
        return try loadMeshes(from: url, device: device)
    }

    static func loadMeshes(from url: URL, device: MTLDevice) throws -> [MTKMesh] {
        let allocator = MTKMeshBufferAllocator(device: device)
        let asset = MDLAsset(url: url, vertexDescriptor: nil, bufferAllocator: allocator)
        asset.loadTextures()
        let sourceMeshes = asset.childObjects(of: MDLMesh.self).compactMap { $0 as? MDLMesh }
        guard !sourceMeshes.isEmpty else { throw AssetError.noMeshes(url.lastPathComponent) }
        return try sourceMeshes.map { try MTKMesh(mesh: $0, device: device) }
    }

    enum AssetError: LocalizedError {
        case missingResource(String)
        case noMeshes(String)

        var errorDescription: String? {
            switch self {
            case .missingResource(let name): return "Missing converted character asset: \(name).usdz, \(name).usd, or \(name).obj in the app bundle or Documents/Characters."
            case .noMeshes(let name): return "USD asset contains no mesh objects: \(name)"
            }
        }
    }
}
