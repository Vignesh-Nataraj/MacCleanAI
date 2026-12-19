import SwiftUI

struct GlowingScanButton: View {
    let isScanning: Bool
    let progress: Double
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(LinearGradient(colors: Theme.smartCare, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 74, height: 74)
                    .shadow(color: Theme.smartCare[1].opacity(hovering ? 0.65 : 0.35), radius: hovering ? 28 : 18, y: 5)
                Circle().stroke(.white.opacity(0.7), lineWidth: 1).frame(width: 69, height: 69)
                if isScanning {
                    Circle().trim(from: 0, to: progress).stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 83, height: 83).rotationEffect(.degrees(-90))
                    Image(systemName: "stop.fill").font(.system(size: 16, weight: .bold))
                } else {
                    VStack(spacing: 2) {
                        Image(systemName: "sparkle.magnifyingglass").font(.system(size: 19, weight: .medium))
                        Text("Scan").font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                }
            }
            .foregroundStyle(.white)
            .frame(width: 88, height: 88)
            .scaleEffect(hovering ? 1.04 : 1)
            .animation(.spring(response: 0.45, dampingFraction: 0.82), value: hovering)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityLabel(isScanning ? "Stop scan" : "Scan your Mac")
    }
}
