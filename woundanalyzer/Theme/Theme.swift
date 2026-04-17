import SwiftUI
import UIKit

// MARK: - MLC Color Palette

extension Color {
    static let mlcNavy = Color(red: 0.10, green: 0.21, blue: 0.36)
    static let mlcBlue = Color(red: 0.17, green: 0.42, blue: 0.69)
    static let mlcLightBlue = Color(red: 0.93, green: 0.96, blue: 1.0)
    static let mlcSky = Color(red: 0.56, green: 0.77, blue: 0.95)
    static let mlcGreen = Color(red: 0.22, green: 0.63, blue: 0.41)
    static let mlcRed = Color(red: 0.90, green: 0.24, blue: 0.24)
    static let mlcAmber = Color(red: 0.84, green: 0.62, blue: 0.18)
    static let mlcBackground = Color(red: 0.97, green: 0.98, blue: 0.99)
    static let mlcSurface = Color.white
    static let mlcTextSecondary = Color(red: 0.44, green: 0.50, blue: 0.59)
}

// MARK: - Gradients

extension LinearGradient {
    static let mlcPrimary = LinearGradient(
        colors: [Color.mlcNavy, Color.mlcBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    static let mlcHeader = LinearGradient(
        colors: [Color.mlcNavy, Color.mlcBlue, Color.mlcSky.opacity(0.8)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Card Style Modifier

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.mlcSurface)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        modifier(CardStyle(padding: padding))
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.mlcBlue)
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.mlcNavy)
                .textCase(.uppercase)
                .tracking(0.5)
        }
    }
}

// MARK: - Form Field

struct FormField: View {
    let icon: String
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var axis: Axis = .horizontal

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.mlcTextSecondary)
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(.mlcBlue)
                    .frame(width: 20)
                if axis == .vertical {
                    TextField(placeholder, text: $text, axis: .vertical)
                        .font(.system(size: 16))
                        .lineLimit(2...5)
                } else {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 16))
                }
            }
            Divider()
        }
    }
}

// MARK: - Rounded Corner Shape

struct RoundedCornerShape: Shape {
    var corners: UIRectCorner
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
