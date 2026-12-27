//
//  ImageViews.swift
//  Chat
//

import SwiftUI
import UIKit

struct ImagePreview: Identifiable {
    let id = UUID()
    let data: Data
}

struct MessageImageView: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                let ratio = image.size.height / max(image.size.width, 1)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 240, height: min(240 * ratio, 320))
                    .clipped()
            } else {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.tertiarySystemFill))
                    .frame(width: 240, height: 180)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .task(id: data.count) {
            if image == nil {
                image = UIImage(data: data)
            }
        }
    }
}

struct ImageViewer: View {
    let data: Data

    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .scaleEffect(scale)
                    .gesture(
                        MagnifyGesture()
                            .onChanged { value in
                                scale = min(max(lastScale * value.magnification, 1), 4)
                            }
                            .onEnded { _ in
                                lastScale = scale
                            }
                    )
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(.white.opacity(0.2)))
            }
            .padding(16)
            .accessibilityLabel("Close")
        }
        .statusBarHidden()
    }
}
