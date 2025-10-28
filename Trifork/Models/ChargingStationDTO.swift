//
//  ChargingStationDTO.swift
//  Trifork
//
//  Created by Jakub Lawicki on 24.10.2025.
//

import Foundation
import CoreLocation
import OSLog

fileprivate let logger = Logger(subsystem: "jl.Trifork", category: "ChargingStationDTO")

struct ChargingStationDTO: Decodable {
    let id: String
    let coordinates: CLLocationCoordinate2D
    let availability: ChargingStation.Availability
    let facilities: [ChargingFacility]
    let names: [ChargingStationName]?
    var maxPower: Int {
        facilities.map(\.power).max() ?? 0
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case geometry
        case properties
    }
    
    private enum GeometryKeys: String, CodingKey {
        case type
        case coordinates
    }

    private enum PropertiesKeys: String, CodingKey {
        case evseStatus = "EvseStatus"
        case chargingFacilities = "ChargingFacilities"
        case chargingStationNames = "ChargingStationNames"
    }
    
    struct ChargingFacility: Decodable {
        var power: Int
        
        enum CodingKeys: String, CodingKey {
            case power = "Power"
        }
        
        init(maxPower: Int) {
            self.power = maxPower
        }
    }
    
    struct ChargingStationName: Decodable {
        var lang: String
        var value: String
        
        init(lang: String, value: String) {
            self.lang = lang
            self.value = value
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)

        // Nested decode for geometry.coordinates
        let geometry = try container.nestedContainer(keyedBy: GeometryKeys.self, forKey: .geometry)
        let coordinatesData = try geometry.decode([Double].self, forKey: .coordinates)
        coordinates = CLLocationCoordinate2D(latitude: coordinatesData[1], longitude: coordinatesData[0])
        
        // Nested decode for properties
        let properties = try container.nestedContainer(keyedBy: PropertiesKeys.self, forKey: .properties)
        let status = try properties.decode(String.self, forKey: .evseStatus)
        if let av = ChargingStation.Availability(rawValue: status) {
            availability = av
        } else {
            availability = .unknown
            logger.warning("Unknown availability status: \(status)")
        }
        let chargingFacilities = try properties.decode([ChargingFacility].self, forKey: .chargingFacilities)
        facilities = chargingFacilities
        let stationNames = try properties.decodeIfPresent([ChargingStationName].self, forKey: .chargingStationNames)
        names = stationNames
    }
}

