// SPDX-License-Identifier: MIT
/*
 * SensorStatus.swift - Offline and spike states sent with a sensor's reading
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

import Foundation

enum SensorState {
    case offline
    case spike
}

extension AqiResponse {
    /// Why a ground sensor has no live reading, or nil when it is reporting.
    /// Older payloads without status_detail still count as offline when the
    /// backend swapped in Open-Meteo numbers for the whole sensor.
    var sensorState: SensorState? {
        if let detail = statusDetail {
            switch detail.state?.lowercased() {
            case "spike": return .spike
            case "offline": return .offline
            default: return nil
            }
        }
        return isSensorOffline ? .offline : nil
    }

    /// The one line under a zone name, e.g. Offline · last seen 2h ago
    var statusShortLine: String {
        guard let state = sensorState else { return "" }
        let detail = statusDetail
        if state == .spike {
            if let clears = clearsInText(detail?.spike?.clearsAt) {
                return "Spike protection · clears in \(clears)"
            }
            return "Held back by spike protection"
        }
        if let lastSeen = detail?.lastSeen {
            return "Offline · last seen \(statusAgo(lastSeen))"
        }
        return "Offline · showing a satellite estimate"
    }

    /// "Last reported 2h ago" without the Offline prefix, used in the hero copy
    var statusLastSeenLine: String? {
        guard sensorState == .offline else { return nil }
        if let seen = statusDetail?.lastSeen {
            return "Last reported \(statusAgo(seen))."
        }
        return "This sensor isn't reporting right now."
    }

    var spikeReason: String {
        guard let spike = statusDetail?.spike else { return "" }
        if spike.kind == "ceiling" {
            let pm25 = Int((spike.pm25Limit ?? 600).rounded())
            let pm10 = Int((spike.pm10Limit ?? 900).rounded())
            return "Absolute limit. A reading went over \(pm25) PM2.5 or \(pm10) PM10."
        }
        let jump = Int((spike.jump ?? 0).rounded())
        let limit = Int((spike.jumpLimit ?? 200).rounded())
        return "Rolling limit. PM2.5 rose \(jump) in an hour, over the \(limit) allowed."
    }

    var spikeHeldLine: String? {
        guard let spike = statusDetail?.spike, let pm25 = spike.pm25 else { return nil }
        if let pm10 = spike.pm10 {
            return "Held back PM2.5 \(Int(pm25.rounded())) · PM10 \(Int(pm10.rounded())) µg/m³"
        }
        return "Held back PM2.5 \(Int(pm25.rounded())) µg/m³"
    }

    var statusClearsIn: String? {
        clearsInText(statusDetail?.spike?.clearsAt)
    }
}

extension SensorState {
    var word: String {
        self == .spike ? "SPIKE" : "OFFLINE"
    }

    var title: String {
        self == .spike ? "Spike protection triggered" : "Sensor offline"
    }
}

private func clearsInText(_ clearsAt: Double?) -> String? {
    guard let clearsAt, clearsAt > 0 else { return nil }
    let minutes = max(1, Int(((clearsAt - nowSeconds()) / 60.0).rounded()))
    return "\(minutes) min"
}

private func statusAgo(_ ts: Double?) -> String {
    guard let ts, ts > 0 else { return "a while ago" }
    let minutes = max(0, Int(((nowSeconds() - ts) / 60.0).rounded()))
    if minutes < 60 {
        return "\(minutes)m ago"
    }
    if minutes < 48 * 60 {
        return "\(Int((Double(minutes) / 60.0).rounded()))h ago"
    }
    return "\(Int((Double(minutes) / 1440.0).rounded()))d ago"
}

private func nowSeconds() -> Double {
    Date().timeIntervalSince1970
}
