//
//  ChargingStation.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import CoreLocation
import Foundation
import SwiftData

@Model
final class ChargingStation {
    enum Availability: String, Codable {
        case available = "Available"
        case occupied = "Occupied"
        case outOfService = "OutOfService"
        case unknown = "Unknown"
    }
    
    @Attribute(.unique) var id: String
    @Attribute var maxPower: Int
    @Attribute var availability: Availability
    @Attribute var latitude: Double
    @Attribute var longitude: Double
    @Attribute var name: String
    @Attribute var isFavorite: Bool
    
    init(
        id: String,
        name: String,
        maxPower: Int,
        availability: Availability,
        coordinates: CLLocationCoordinate2D,
        isFavorite: Bool = false
    ) {
        self.id = id
        self.name = name
        self.maxPower = maxPower
        self.availability = availability
        self.latitude = coordinates.latitude
        self.longitude = coordinates.longitude
        self.isFavorite = isFavorite
    }
    
    var coordinates: CLLocationCoordinate2D {
        get { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
    }
}

extension ChargingStation {
    convenience init(from dto: ChargingStationDTO) {
        self.init(
            id: dto.id,
            name: dto.names?.first?.value ?? "No-name",
            maxPower: dto.maxPower,
            availability: dto.availability,
            coordinates: dto.coordinates
        )
    }
}
