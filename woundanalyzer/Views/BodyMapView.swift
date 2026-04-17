import SwiftUI

// MARK: - Wound Marker Model

struct WoundMarker: Identifiable, Equatable {
    let id = UUID()
    var number: Int
    var position: CGPoint // Normalized 0...1 within the body frame
    var label: String

    static func == (lhs: WoundMarker, rhs: WoundMarker) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - BodyMapView

struct BodyMapView: View {
    @Binding var markers: [WoundMarker]
    @State private var bodySize: CGSize = .zero
    @State private var showingLabelSheet = false
    @State private var pendingTapPosition: CGPoint?
    @State private var labelText = ""
    @State private var selectedMarkerID: UUID?
    @State private var animateEntry = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            SectionHeader(title: "Wound Location Map", icon: "figure.stand")

            Text("Tap on the body to mark wound locations")
                .font(.system(size: 13))
                .foregroundColor(.mlcTextSecondary)

            // Body silhouette with markers
            bodyMapArea

            // Wound list
            if !markers.isEmpty {
                woundList
            }
        }
        .sheet(isPresented: $showingLabelSheet) {
            labelInputSheet
        }
    }

    // MARK: - Body Map Area

    private var bodyMapArea: some View {
        ZStack {
            // Background
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        colors: [Color.mlcLightBlue.opacity(0.3), Color.mlcSky.opacity(0.15)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Grid lines for reference
            bodyGrid

            // Body silhouette using SF Symbol
            Image(systemName: "figure.stand")
                .resizable()
                .scaledToFit()
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.mlcNavy.opacity(0.15), Color.mlcBlue.opacity(0.1)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .padding(.horizontal, 60)
                .padding(.vertical, 30)

            // Body outline overlay (a simple custom shape)
            BodyOutlineShape()
                .stroke(Color.mlcNavy.opacity(0.12), lineWidth: 1)
                .padding(16)

            // Wound markers
            GeometryReader { geometry in
                ForEach(markers) { marker in
                    woundMarkerView(marker: marker, in: geometry.size)
                }
            }

            // Tap gesture overlay
            GeometryReader { geometry in
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        let impact = UIImpactFeedbackGenerator(style: .medium)
                        impact.impactOccurred()

                        // Normalize position
                        let normalized = CGPoint(
                            x: location.x / geometry.size.width,
                            y: location.y / geometry.size.height
                        )
                        pendingTapPosition = normalized
                        labelText = anatomicalGuess(for: normalized)
                        showingLabelSheet = true
                    }
                    .onAppear {
                        bodySize = geometry.size
                    }
            }
        }
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.mlcBlue.opacity(0.15), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        .padding(.horizontal, 4)
    }

    // MARK: - Body Grid

    private var bodyGrid: some View {
        Canvas { context, size in
            let gridColor = Color.mlcNavy.opacity(0.04)
            let step: CGFloat = 40

            // Vertical lines
            var x: CGFloat = step
            while x < size.width {
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(path, with: .color(gridColor), lineWidth: 0.5)
                x += step
            }

            // Horizontal lines
            var y: CGFloat = step
            while y < size.height {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(path, with: .color(gridColor), lineWidth: 0.5)
                y += step
            }
        }
    }

    // MARK: - Wound Marker View

    private func woundMarkerView(marker: WoundMarker, in size: CGSize) -> some View {
        let x = marker.position.x * size.width
        let y = marker.position.y * size.height
        let isSelected = selectedMarkerID == marker.id

        return ZStack {
            // Pulse ring
            Circle()
                .stroke(Color.mlcRed.opacity(0.3), lineWidth: 2)
                .frame(width: isSelected ? 36 : 28, height: isSelected ? 36 : 28)
                .scaleEffect(isSelected ? 1.3 : 1.0)
                .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: isSelected)

            // Main circle
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.mlcRed, Color.mlcRed.opacity(0.8)],
                        center: .center,
                        startRadius: 0,
                        endRadius: 14
                    )
                )
                .frame(width: 26, height: 26)
                .shadow(color: Color.mlcRed.opacity(0.4), radius: 4, x: 0, y: 2)

            // Number
            Text("\(marker.number)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.white)
        }
        .position(x: x, y: y)
        .onTapGesture {
            let impact = UIImpactFeedbackGenerator(style: .light)
            impact.impactOccurred()
            withAnimation(.spring(response: 0.3)) {
                selectedMarkerID = selectedMarkerID == marker.id ? nil : marker.id
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Wound List

    private var woundList: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Marked Wounds (\(markers.count))", icon: "list.bullet.circle.fill")

            ForEach(markers) { marker in
                HStack(spacing: 12) {
                    // Number badge
                    ZStack {
                        Circle()
                            .fill(Color.mlcRed)
                            .frame(width: 28, height: 28)
                        Text("\(marker.number)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Wound \(marker.number)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.mlcNavy)

                        Text(marker.label.isEmpty ? "No label" : marker.label)
                            .font(.system(size: 12))
                            .foregroundColor(.mlcTextSecondary)
                    }

                    Spacer()

                    // Delete button
                    Button {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        withAnimation(.spring(response: 0.3)) {
                            markers.removeAll { $0.id == marker.id }
                            renumberMarkers()
                        }
                    } label: {
                        Image(systemName: "trash.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.mlcRed.opacity(0.6))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(selectedMarkerID == marker.id ? Color.mlcRed.opacity(0.06) : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(selectedMarkerID == marker.id ? Color.mlcRed.opacity(0.2) : Color.clear, lineWidth: 1)
                )
                .onTapGesture {
                    withAnimation(.spring(response: 0.3)) {
                        selectedMarkerID = selectedMarkerID == marker.id ? nil : marker.id
                    }
                }
            }
        }
    }

    // MARK: - Label Input Sheet

    private var labelInputSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(LinearGradient.mlcPrimary)

                    Text("Mark Wound Location")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.mlcNavy)
                }
                .padding(.top, 20)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Anatomical Location")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.mlcTextSecondary)

                    HStack(spacing: 10) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.mlcBlue)

                        TextField("e.g., Right forearm, anterior surface", text: $labelText)
                            .font(.system(size: 16))
                            .textFieldStyle(.plain)
                    }

                    Divider()
                }
                .padding(.horizontal, 24)

                // Quick location tags
                VStack(alignment: .leading, spacing: 8) {
                    Text("Quick Select")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.mlcTextSecondary)
                        .padding(.horizontal, 24)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(quickLocations, id: \.self) { location in
                                Button {
                                    labelText = location
                                } label: {
                                    Text(location)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(labelText == location ? .white : .mlcBlue)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule()
                                                .fill(labelText == location ? Color.mlcBlue : Color.mlcLightBlue)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                    }
                }

                Spacer()
            }
            .background(Color.mlcBackground)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingLabelSheet = false
                        pendingTapPosition = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        addMarker()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - Helpers

    private func addMarker() {
        guard let position = pendingTapPosition else { return }

        let newMarker = WoundMarker(
            number: markers.count + 1,
            position: position,
            label: labelText
        )

        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            markers.append(newMarker)
        }

        let notification = UINotificationFeedbackGenerator()
        notification.notificationOccurred(.success)

        showingLabelSheet = false
        pendingTapPosition = nil
        labelText = ""
    }

    private func renumberMarkers() {
        for (index, _) in markers.enumerated() {
            markers[index].number = index + 1
        }
    }

    /// Guess anatomical location based on tap position on the body map
    private func anatomicalGuess(for position: CGPoint) -> String {
        let x = position.x
        let y = position.y

        // Head region
        if y < 0.15 {
            if x < 0.4 { return "Scalp, left side" }
            if x > 0.6 { return "Scalp, right side" }
            return "Scalp, vertex"
        }

        // Neck
        if y >= 0.15 && y < 0.20 {
            return "Neck"
        }

        // Shoulders & upper trunk
        if y >= 0.20 && y < 0.30 {
            if x < 0.30 { return "Left shoulder" }
            if x > 0.70 { return "Right shoulder" }
            return "Chest, upper"
        }

        // Mid trunk / arms
        if y >= 0.30 && y < 0.50 {
            if x < 0.25 { return "Left upper arm" }
            if x > 0.75 { return "Right upper arm" }
            if x < 0.40 { return "Left side of trunk" }
            if x > 0.60 { return "Right side of trunk" }
            return "Abdomen"
        }

        // Lower trunk / forearms
        if y >= 0.50 && y < 0.60 {
            if x < 0.25 { return "Left forearm" }
            if x > 0.75 { return "Right forearm" }
            return "Lower abdomen / pelvis"
        }

        // Thighs
        if y >= 0.60 && y < 0.75 {
            if x < 0.42 { return "Left thigh" }
            if x > 0.58 { return "Right thigh" }
            return "Thigh, medial"
        }

        // Legs
        if y >= 0.75 && y < 0.90 {
            if x < 0.42 { return "Left leg" }
            if x > 0.58 { return "Right leg" }
            return "Leg"
        }

        // Feet
        if x < 0.42 { return "Left foot" }
        if x > 0.58 { return "Right foot" }
        return "Foot"
    }

    private let quickLocations = [
        "Scalp",
        "Forehead",
        "Face",
        "Neck",
        "Right arm",
        "Left arm",
        "Chest",
        "Abdomen",
        "Back",
        "Right thigh",
        "Left thigh",
        "Right leg",
        "Left leg",
        "Right hand",
        "Left hand"
    ]
}

// MARK: - Body Outline Shape (Simplified Anterior)

struct BodyOutlineShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let w = rect.width
        let h = rect.height
        let cx = rect.midX

        // Head (oval)
        let headRadius = w * 0.08
        let headCenterY = h * 0.08
        path.addEllipse(in: CGRect(
            x: cx - headRadius,
            y: headCenterY - headRadius,
            width: headRadius * 2,
            height: headRadius * 2.4
        ))

        // Neck
        let neckTop = headCenterY + headRadius * 1.3
        let neckWidth = w * 0.04
        path.move(to: CGPoint(x: cx - neckWidth, y: neckTop))
        path.addLine(to: CGPoint(x: cx - neckWidth, y: h * 0.17))
        path.move(to: CGPoint(x: cx + neckWidth, y: neckTop))
        path.addLine(to: CGPoint(x: cx + neckWidth, y: h * 0.17))

        // Shoulders
        let shoulderY = h * 0.19
        let shoulderWidth = w * 0.28
        path.move(to: CGPoint(x: cx - neckWidth * 2, y: shoulderY))
        path.addQuadCurve(
            to: CGPoint(x: cx - shoulderWidth, y: shoulderY + h * 0.02),
            control: CGPoint(x: cx - shoulderWidth * 0.7, y: shoulderY - h * 0.01)
        )

        path.move(to: CGPoint(x: cx + neckWidth * 2, y: shoulderY))
        path.addQuadCurve(
            to: CGPoint(x: cx + shoulderWidth, y: shoulderY + h * 0.02),
            control: CGPoint(x: cx + shoulderWidth * 0.7, y: shoulderY - h * 0.01)
        )

        // Torso (simple rectangle-ish)
        let torsoWidth = w * 0.18
        path.move(to: CGPoint(x: cx - torsoWidth, y: h * 0.19))
        path.addLine(to: CGPoint(x: cx - torsoWidth * 0.85, y: h * 0.50))
        path.move(to: CGPoint(x: cx + torsoWidth, y: h * 0.19))
        path.addLine(to: CGPoint(x: cx + torsoWidth * 0.85, y: h * 0.50))

        // Arms (lines)
        let armStartY = shoulderY + h * 0.02
        path.move(to: CGPoint(x: cx - shoulderWidth, y: armStartY))
        path.addQuadCurve(
            to: CGPoint(x: cx - w * 0.35, y: h * 0.52),
            control: CGPoint(x: cx - w * 0.33, y: h * 0.35)
        )

        path.move(to: CGPoint(x: cx + shoulderWidth, y: armStartY))
        path.addQuadCurve(
            to: CGPoint(x: cx + w * 0.35, y: h * 0.52),
            control: CGPoint(x: cx + w * 0.33, y: h * 0.35)
        )

        // Hips
        let hipY = h * 0.50
        let hipWidth = torsoWidth * 0.9
        path.move(to: CGPoint(x: cx - hipWidth, y: hipY))
        path.addQuadCurve(
            to: CGPoint(x: cx, y: h * 0.55),
            control: CGPoint(x: cx - hipWidth * 0.5, y: h * 0.54)
        )
        path.addQuadCurve(
            to: CGPoint(x: cx + hipWidth, y: hipY),
            control: CGPoint(x: cx + hipWidth * 0.5, y: h * 0.54)
        )

        // Legs
        let legGap = w * 0.04
        let legWidth = w * 0.06

        // Left leg
        path.move(to: CGPoint(x: cx - legGap - legWidth, y: h * 0.55))
        path.addLine(to: CGPoint(x: cx - legGap - legWidth * 0.8, y: h * 0.88))
        path.move(to: CGPoint(x: cx - legGap, y: h * 0.55))
        path.addLine(to: CGPoint(x: cx - legGap + legWidth * 0.2, y: h * 0.88))

        // Right leg
        path.move(to: CGPoint(x: cx + legGap + legWidth, y: h * 0.55))
        path.addLine(to: CGPoint(x: cx + legGap + legWidth * 0.8, y: h * 0.88))
        path.move(to: CGPoint(x: cx + legGap, y: h * 0.55))
        path.addLine(to: CGPoint(x: cx + legGap - legWidth * 0.2, y: h * 0.88))

        // Feet (simple lines)
        let footY = h * 0.89
        path.move(to: CGPoint(x: cx - legGap - legWidth, y: footY))
        path.addLine(to: CGPoint(x: cx - legGap - legWidth * 1.5, y: h * 0.92))
        path.move(to: CGPoint(x: cx + legGap + legWidth, y: footY))
        path.addLine(to: CGPoint(x: cx + legGap + legWidth * 1.5, y: h * 0.92))

        return path
    }
}

// MARK: - Standalone BodyMapView Wrapper

/// A standalone full-screen version with its own state, for use outside of a binding context.
struct StandaloneBodyMapView: View {
    @State private var markers: [WoundMarker] = []

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                BodyMapView(markers: $markers)
                    .padding(16)
            }
            .background(Color.mlcBackground)
            .navigationTitle("Body Map")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Preview

#Preview("Body Map") {
    StandaloneBodyMapView()
}

#Preview("Embedded") {
    struct PreviewWrapper: View {
        @State var markers: [WoundMarker] = [
            WoundMarker(number: 1, position: CGPoint(x: 0.35, y: 0.35), label: "Left upper arm"),
            WoundMarker(number: 2, position: CGPoint(x: 0.5, y: 0.08), label: "Scalp, vertex")
        ]

        var body: some View {
            ScrollView {
                BodyMapView(markers: $markers)
                    .padding(16)
            }
            .background(Color.mlcBackground)
        }
    }

    return PreviewWrapper()
}
