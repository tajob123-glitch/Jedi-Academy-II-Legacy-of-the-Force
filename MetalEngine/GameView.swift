import SwiftUI
import MetalKit

struct GameView: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            MetalGameSurface()
                .ignoresSafeArea()
            VStack(alignment: .leading, spacing: 5) {
                Text("LEGACY OF THE FORCE")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .tracking(2.4)
                Text("THE ABANDONED RELAY  ·  PROTOTYPE")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .allowsHitTesting(false)
            VStack {
                Spacer()
                HStack {
                    Text("DRAG TO LOOK")
                    Spacer()
                    Text("METAL RENDERER")
                }
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .tracking(1.4)
                .foregroundStyle(.white.opacity(0.55))
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
            }
            .allowsHitTesting(false)
        }
        .background(Color.black)
    }
}

private struct MetalGameSurface: UIViewRepresentable {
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
        view.delegate = renderer
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.drag(_:)))
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: MTKView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject {
        var renderer: MetalRenderer?
        @objc func drag(_ gesture: UIPanGestureRecognizer) {
            let delta = gesture.translation(in: gesture.view)
            renderer?.look(deltaX: Float(delta.x), deltaY: Float(delta.y))
            gesture.setTranslation(.zero, in: gesture.view)
        }
    }
}
