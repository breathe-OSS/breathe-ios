// SPDX-License-Identifier: MIT
/*
 * SensorStatusViews.swift - The folded offline / spike hero and its badges
 *
 * Copyright (C) 2026 The Breathe Open Source Project
 * Copyright (C) 2026 sidharthify <wednisegit@gmail.com>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 */

import SwiftUI

extension SensorState {
    var statusColor: Color {
        self == .spike ? Color(hex: 0xE8710A) : Color(hex: 0x5F6368)
    }

    var statusSymbol: String {
        self == .spike ? "bolt.fill" : "eye.slash.fill"
    }
}

struct SensorStatusGlyph: View {
    let state: SensorState
    var size: CGFloat = 20

    var body: some View {
        Image(systemName: state.statusSymbol)
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.62, height: size * 0.62)
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(state.statusColor, in: Circle())
            .accessibilityHidden(true)
    }
}

// the AQI hero becomes a short explanation of why there is no live reading,
// with the satellite number kept in a chip underneath it
struct SensorStatusHero: View {
    let zone: AqiResponse
    let state: SensorState
    let aqi: Int
    let isUsAqi: Bool

    private var standard: String {
        AqiPalette.standardName(isUsAqi: isUsAqi)
    }

    private var explanation: String {
        switch state {
        case .spike:
            let clears = zone.statusClearsIn ?? "a few minutes"
            return "Triggered by very high or unnatural readings. \(zone.spikeReason) Clears in \(clears). You can still view historical data."
        case .offline:
            return "\(zone.statusLastSeenLine ?? "") You can still view the historical data from when it was online."
        }
    }

    private var held: String? {
        state == .spike ? zone.spikeHeldLine : nil
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

        ZStack(alignment: .topTrailing) {
            Image(systemName: state.statusSymbol)
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)
                .foregroundStyle(Color.primary.opacity(0.10))
                .padding(.top, 8)
                .padding(.trailing, 4)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    SensorStatusGlyph(state: state, size: 24)
                    Text(state.title)
                        .font(.headline)
                        .fontWeight(.bold)
                }
                Text(explanation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
                if let held {
                    Text(held)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.top, 6)
                }
                Text(state.word)
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.top, 20)
                Text("Satellite \(aqi) \(standard)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color(.tertiarySystemFill)))
                    .padding(.top, 6)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            shape
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(shape.fill(state.statusColor.opacity(0.12)))
        )
        .clipShape(shape)
        .accessibilityElement(children: .combine)
    }
}
