//
//  DataService.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import Combine
import CoreLocation
import OSLog
import Foundation

fileprivate let logger = Logger(subsystem: "jl.Trifork", category: "DataService")

@MainActor
protocol DataService {
    func fetchChargingStations(inRadiusOf radius: Double, ofPosition position: CLLocationCoordinate2D) async throws -> (stations: [ChargingStationDTO], timestamp: Date)
}

final class DefaultDataService: DataService {
    func fetchChargingStations(
        inRadiusOf radius: Double,
        ofPosition position: CLLocationCoordinate2D) async throws -> (stations: [ChargingStationDTO], timestamp: Date) {
            guard let url = buildWFSQueryURL(
                baseURL: "http://ich-tanke-strom.switzerlandnorth.cloudapp.azure.com:8080/geoserver/ich-tanke-strom/ows",
                typeName: "ich-tanke-strom:evse",
                latitude: position.latitude,
                longitude: position.longitude,
                radiusMeters: radius
            ) else { return (stations: [], timestamp: Date()) }
            logger.info("Will dispatch query to: \(url)")
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let collection = try JSONDecoder().decode(FeatureCollectionDTO.self, from: data)
                logger.info("Received \(collection.features.count) stations from the server")
                guard let timestamp = ISO8601DateFormatter()
                    .withFractionalSecondsDate(from: collection.timeStamp) else {
                    return (stations: [], timestamp: Date())
                }
                let withinRadius = collection.features.filter { $0.coordinates.distance(to: position) <= radius }
                logger.info("Filtered out \(collection.features.count - withinRadius.count) stations outside of radius (\(radius.formatted(.number.precision(.fractionLength(0))))m)")
                return (stations: withinRadius, timestamp: timestamp)
            } catch {
                logger.error("Failed to fetch data: \(error)")
                return (stations: [], timestamp: Date())
            }
            
            
        }
    
    private func buildWFSQueryURL(
        baseURL: String,
        typeName: String,
        latitude: Double,
        longitude: Double,
        radiusMeters: Double,
        maxFeatures: Int = 50
    ) -> URL? {
        
        var components = URLComponents(string: baseURL)
        
        let latDelta = 0.009
        let lonDelta = 0.0133
        
        let minLat = latitude - latDelta
        let maxLat = latitude + latDelta
        let minLon = longitude - lonDelta
        let maxLon = longitude + lonDelta
        
        // Prepare query parameters
        let queryItems = [
            URLQueryItem(name: "service", value: "WFS"),
            URLQueryItem(name: "version", value: "1.0.0"),
            URLQueryItem(name: "request", value: "GetFeature"),
            URLQueryItem(name: "typeName", value: typeName),
            URLQueryItem(name: "maxFeatures", value: "\(maxFeatures)"),
            URLQueryItem(name: "outputFormat", value: "application/json"),
            URLQueryItem(
                name: "cql_filter",
                value: "BBOX(geometry, \(minLon), \(minLat), \(maxLon), \(maxLat))"
            )
        ]
        
        components?.queryItems = queryItems
        return components?.url
    }
}

extension CLLocationCoordinate2D {
    func distance(to other: CLLocationCoordinate2D) -> Double {
        let R = 6371000.0
        let φ1 = latitude * .pi / 180
        let φ2 = other.latitude * .pi / 180
        let Δφ = (other.latitude - latitude) * .pi / 180
        let Δλ = (other.longitude - longitude) * .pi / 180
        let a = sin(Δφ / 2) * sin(Δφ / 2) + cos(φ1) * cos(φ2) * sin(Δλ / 2) * sin(Δλ / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return R * c
    }
}

class MockDataService: DataService {
    func fetchChargingStations(
        inRadiusOf radius: Double,
        ofPosition position: CLLocationCoordinate2D) async throws -> (stations: [ChargingStationDTO], timestamp: Date) {
            let delay = UInt64.random(in: 100_000_000...1_000_000_000)
            try? await Task.sleep(nanoseconds: delay)
            let chargingStations = [
                ChargingStationDTO(
                    id: "0",
                    names: [ChargingStationDTO.ChargingStationName(lang: "EN", value: "Denner charger")],
                    coordinates: CLLocationCoordinate2D.denner,
                    maxPower: 50,
                    availability: .available),
                ChargingStationDTO(
                    id: "1",
                    names: [ChargingStationDTO.ChargingStationName(lang: "EN", value: "Coop charger")],
                    coordinates: CLLocationCoordinate2D.coop,
                    maxPower: 100,
                    availability: .occupied),
                ChargingStationDTO(
                    id: "2",
                    names: [ChargingStationDTO.ChargingStationName(lang: "EN", value: "Migros charger")],
                    coordinates: CLLocationCoordinate2D.migros,
                    maxPower: 300,
                    availability: .unknown),
                ChargingStationDTO(
                    id: "3",
                    names: [ChargingStationDTO.ChargingStationName(lang: "EN", value: "La Taqueria charger")],
                    coordinates: CLLocationCoordinate2D.laTaqueria,
                    maxPower: 300,
                    availability: .available),
                ChargingStationDTO(
                    id: "4",
                    names: [ChargingStationDTO.ChargingStationName(lang: "EN", value: "Musti grill charger")],
                    coordinates: CLLocationCoordinate2D.mustiGrill,
                    maxPower: 200,
                    availability: .available)
            ]
            return (stations: chargingStations, timestamp: Date())
        }
}

// For mocking
private extension ChargingStationDTO {
    init(
        id: String,
        names: [ChargingStationDTO.ChargingStationName],
        coordinates: CLLocationCoordinate2D,
        maxPower: Int,
        availability: ChargingStation.Availability
    ) {
        self.id = id
        self.names = names
        self.coordinates = coordinates
        self.facilities = [
            ChargingFacility(maxPower: maxPower)
        ]
        self.availability = availability
    }
}

extension CLLocationCoordinate2D {
    static let home = CLLocationCoordinate2D(latitude: 47.388714, longitude: 8.483130)
    static let triforkSchindellegi = CLLocationCoordinate2D(latitude: 47.1775736118165, longitude: 8.70986849153582)
    static let triforkOerlikon = CLLocationCoordinate2D(latitude: 47.41095857703261, longitude: 8.542708596612222)
    static let denner = CLLocationCoordinate2D(latitude: 47.38915116997236, longitude: 8.483701031214405)
    static let coop = CLLocationCoordinate2D(latitude: 47.38775449944948, longitude: 8.485438289712627)
    static let migros = CLLocationCoordinate2D(latitude: 47.3883979416714, longitude: 8.48698203449024)
    static let laTaqueria = CLLocationCoordinate2D(latitude: 47.388791911556694, longitude: 8.486334099544633)
    static let mustiGrill = CLLocationCoordinate2D(latitude: 47.38764277694312, longitude: 8.488102145115347)
    
}
