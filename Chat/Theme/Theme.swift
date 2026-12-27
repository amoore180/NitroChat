//
//  Theme.swift
//  Chat
//

import SwiftUI

enum AccentPalette {
    static let colors: [Color] = [
        Color(red: 0.04, green: 0.48, blue: 0.98),
        Color(red: 0.35, green: 0.34, blue: 0.84),
        Color(red: 0.68, green: 0.32, blue: 0.87),
        Color(red: 0.91, green: 0.26, blue: 0.45),
        Color(red: 1.00, green: 0.45, blue: 0.13),
        Color(red: 0.03, green: 0.64, blue: 0.56),
        Color(red: 0.20, green: 0.68, blue: 0.32),
        Color(red: 0.90, green: 0.22, blue: 0.29)
    ]

    static let names = ["Blue", "Indigo", "Purple", "Rose", "Orange", "Teal", "Green", "Red"]

    static func color(_ index: Int) -> Color {
        colors[abs(index) % colors.count]
    }

    static func name(_ index: Int) -> String {
        names[abs(index) % names.count]
    }
}

private struct ThemeColorKey: EnvironmentKey {
    static let defaultValue = AccentPalette.color(0)
}

extension EnvironmentValues {
    var theme: Color {
        get { self[ThemeColorKey.self] }
        set { self[ThemeColorKey.self] = newValue }
    }
}

enum Preferences {
    static let myNameKey = "myName"
    static let accentIndexKey = "accentIndex"
    static let didOnboardKey = "didOnboard"
}

struct ColorDotPicker: View {
    let colors: [Color]
    let names: [String]
    @Binding var selected: Int
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: 12) {
            ForEach(colors.indices, id: \.self) { index in
                Button {
                    withAnimation(.snappy) { selected = index }
                } label: {
                    Circle()
                        .fill(colors[index])
                        .frame(width: size, height: size)
                        .overlay {
                            if selected == index {
                                Circle()
                                    .stroke(Color.primary, lineWidth: 2)
                                    .padding(-3)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(names.indices.contains(index) ? names[index] : "Color")
                .accessibilityAddTraits(selected == index ? .isSelected : [])
            }
        }
    }
}
