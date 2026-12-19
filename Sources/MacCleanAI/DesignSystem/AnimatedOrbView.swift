import SwiftUI

struct AnimatedOrbView: View {
    var isScanning = false
    @State private var rotate = false

    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Theme.smartCare[1].opacity(0.35), Theme.smartCare[2].opacity(0.10), .clear], center: .center, startRadius: 10, endRadius: 170))
                .frame(width: 360, height: 360).blur(radius: 12)
            ForEach(0..<3, id: \.self) { index in
                Circle().stroke(AngularGradient(colors: [Theme.smartCare[0].opacity(0.1), Theme.smartCare[1].opacity(0.9), Theme.smartCare[2].opacity(0.3), Theme.smartCare[0].opacity(0.1)], center: .center), style: StrokeStyle(lineWidth: index == 0 ? 2 : 1, dash: isScanning ? [] : [2, 5]))
                    .frame(width: CGFloat(172 + index * 30), height: CGFloat(172 + index * 30))
                    .rotationEffect(.degrees(rotate ? (index.isMultiple(of: 2) ? 360 : -360) : 0))
                    .opacity(index == 2 ? 0.48 : 0.8)
            }
            ZStack {
                Circle().fill(RadialGradient(colors: [Color(hex: 0xF2B8FF), Color(hex: 0xA855F7), Color(hex: 0x533B9A), Color(hex: 0x19203D)], center: .init(x: 0.32, y: 0.27), startRadius: 1, endRadius: 102))
                Circle().fill(AngularGradient(colors: [Theme.smartCare[0].opacity(0.52), .clear, Theme.smartCare[2].opacity(0.65), .clear, Theme.smartCare[0].opacity(0.52)], center: .center)).blur(radius: 10)
                Ellipse().fill(.white.opacity(0.55)).frame(width: 34, height: 14).blur(radius: 8).rotationEffect(.degrees(-36)).offset(x: -30, y: -34)
            }
            .frame(width: 142, height: 142)
            .overlay(Circle().stroke(.white.opacity(0.38), lineWidth: 1))
            .shadow(color: Theme.smartCare[1].opacity(0.65), radius: 34)
        }
        .frame(width: 360, height: 360)
        .onAppear {
            startScanAnimationIfNeeded()
        }
        .onChange(of: isScanning) { _, scanning in
            if scanning { startScanAnimationIfNeeded() }
            else { withAnimation(.easeOut(duration: 0.25)) { rotate = false } }
        }
        .accessibilityHidden(true)
    }

    private func startScanAnimationIfNeeded() {
        guard isScanning else { return }
        withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) { rotate = true }
    }
}

#Preview { AnimatedOrbView(isScanning: true).frame(width: 420, height: 420).background(Theme.canvasTop) }
