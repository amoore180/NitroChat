//
//  AvatarView.swift
//  Chat
//

import SwiftUI

enum AvatarPalette {
    static let colors: [Color] = [.blue, .green, .orange, .pink, .purple, .teal, .red, .indigo]
    static let names = ["Blue", "Green", "Orange", "Pink", "Purple", "Teal", "Red", "Indigo"]

    static func color(_ index: Int) -> Color {
        colors[abs(index) % colors.count]
    }
}

extension String {
    var initials: String {
        let parts = split(separator: " ").prefix(2)
        let letters = parts.compactMap { $0.first }.map(String.init).joined()
        return letters.isEmpty ? "?" : letters.uppercased()
    }
}

struct AvatarView: View {
    let name: String
    let colorIndex: Int
    var size: CGFloat = 52

    var body: some View {
        Circle()
            .fill(AvatarPalette.color(colorIndex))
            .frame(width: size, height: size)
            .overlay {
                Text(name.initials)
                    .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 12) {
        AvatarView(name: "Maya Chen", colorIndex: 0)
        AvatarView(name: "Alex Rivera", colorIndex: 2, size: 30)
    }
}
