import SwiftUI

struct StorageBarView: View {
    let segments: [(String, Double, Color)]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { proxy in
                HStack(spacing: 3) {
                    ForEach(Array(segments.enumerated()), id: \.offset) { _, item in
                        Capsule().fill(item.2).frame(width: max(3, proxy.size.width * item.1))
                    }
                }
            }.frame(height: 9)
            HStack(spacing: 14) {
                ForEach(Array(segments.enumerated()), id: \.offset) { _, item in
                    HStack(spacing: 5) {
                        Circle().fill(item.2).frame(width: 6, height: 6)
                        Text(item.0).font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }
}

#Preview { StorageBarView(segments: [("Apps", 0.36, .purple), ("Dev", 0.18, .cyan), ("System", 0.2, .orange), ("Media", 0.14, .pink), ("Free", 0.12, .white.opacity(0.15))]).padding().background(Theme.canvasTop) }
