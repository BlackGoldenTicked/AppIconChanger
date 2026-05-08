import AppKit
import SwiftUI

struct IconTransitionView: View {
    let appID: String
    let originalIcon: NSImage
    let newIconURL: URL?

    @State private var phase: Phase = .idle
    @State private var displayedIcon: NSImage?
    @State private var pendingIcon: NSImage?
    @State private var eraseProgress: Double = 0
    @State private var drawProgress: Double = 0

    private enum Phase { case idle, erasing, drawing }

    private var shownIcon: NSImage { displayedIcon ?? originalIcon }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .controlBackgroundColor))
                .strokeBorder(Color.secondary.opacity(0.25))
            iconContent
        }
        .frame(width: 108, height: 108)
        .onChange(of: newIconURL) { _, url in
            guard let url, let icon = NSImage(contentsOf: url) else { return }
            pendingIcon = icon
            startAnimation()
        }
        .onChange(of: appID) { _, _ in
            phase = .idle
            displayedIcon = nil
            pendingIcon = nil
        }
    }

    @ViewBuilder
    private var iconContent: some View {
        switch phase {
        case .idle:
            iconImage(shownIcon)
        case .erasing:
            iconImage(shownIcon)
                .mask(EraserMaskShape(progress: eraseProgress))
        case .drawing:
            if let pending = pendingIcon {
                iconImage(pending)
                    .mask(BrushMaskShape(progress: drawProgress))
            }
        }
    }

    private func iconImage(_ nsImage: NSImage) -> some View {
        Image(nsImage: nsImage)
            .resizable()
            .scaledToFit()
            .padding(12)
    }

    private func startAnimation() {
        phase = .erasing
        eraseProgress = 0
        withAnimation(.easeIn(duration: 0.6)) {
            eraseProgress = 1
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.62))
            phase = .drawing
            drawProgress = 0
            withAnimation(.easeOut(duration: 0.6)) {
                drawProgress = 1
            }
            try? await Task.sleep(for: .seconds(0.62))
            displayedIcon = pendingIcon
            phase = .idle
        }
    }
}

// MARK: - Eraser mask: sweeps left → right, leaving transparency behind

private struct EraserMaskShape: Shape, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let sweepX = rect.width * CGFloat(progress)
        let amplitude: CGFloat = 5
        let steps = 32
        var path = Path()

        // Keep the RIGHT side visible (not-yet-erased region)
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: sweepX, y: rect.maxY))

        for i in stride(from: steps, through: 0, by: -1) {
            let t = CGFloat(i) / CGFloat(steps)
            let y = rect.height * t
            let x = sweepX + sin(t * .pi * 7) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.closeSubpath()
        return path
    }
}

// MARK: - Brush mask: paints new icon left → right

private struct BrushMaskShape: Shape, Animatable {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let sweepX = rect.width * CGFloat(progress)
        let amplitude: CGFloat = 6
        let steps = 32
        var path = Path()

        // Reveal the LEFT side progressively (painted region)
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))

        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let y = rect.height * t
            let x = sweepX + sin(t * .pi * 6) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }

        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
