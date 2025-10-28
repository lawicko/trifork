//
//  Utils.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import CoreLocation
import Foundation
import SwiftData
import SwiftUI

let dateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "d MMMM yyyy 'at' HH:mm:ss"
    return f
}()


protocol UpdatableModel {
    func update(from other: Self)
}

extension ChargingStation: UpdatableModel {
    func update(from other: ChargingStation) {
        id = other.id
        maxPower = other.maxPower
        availability = other.availability
    }
}

extension ModelContext {
    func upsertChargingStation(_ model: ChargingStation) throws {
        let id = model.id
        let descriptor = FetchDescriptor<ChargingStation>(
            predicate: #Predicate { $0.id == id }
        )
        
        if let existing = try fetch(descriptor).first {
            existing.update(from: model)
        } else {
            insert(model)
        }
    }
}

extension ISO8601DateFormatter {
    func withFractionalSecondsDate(from string: String) -> Date? {
        self.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return self.date(from: string)
    }
}

extension Color {
    init?(hex: String) {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hexString.hasPrefix("#") {
            hexString.removeFirst()
        }
        
        // Must be 6 characters (RRGGBB)
        guard hexString.count == 6, let hexNumber = Int(hexString, radix: 16) else {
            return nil
        }
        
        let r = Double((hexNumber & 0xFF0000) >> 16) / 255.0
        let g = Double((hexNumber & 0x00FF00) >> 8) / 255.0
        let b = Double(hexNumber & 0x0000FF) / 255.0
        
        self.init(red: r, green: g, blue: b)
    }
}

extension CLLocationCoordinate2D {
    var formattedDescription: String {
        String(format: "(%.5f, %.5f)", latitude, longitude)
    }
}

extension Int {
    var kilowattsFormatted: String {
        Measurement(value: Double(self), unit: UnitPower.kilowatts)
            .formatted(.measurement(width: .abbreviated, usage: .asProvided))
    }
}

extension ChargingStation {
    var color: Color {
        switch availability {
        case .available:
                .green
        case .occupied:
                .red
        case .outOfService:
                .gray
        case .unknown:
                .gray.opacity(0.5)
        }
    }
}
