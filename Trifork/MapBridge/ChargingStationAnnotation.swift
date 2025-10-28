//
//  ChargingStationAnnotation.swift
//  Trifork
//
//  Created by Jakub Lawicki on 27.10.2025.
//

import MapKit

class ChargingStationAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let title: String?
    let subtitle: String?

    init(chargingStation: ChargingStation) {
        self.coordinate = chargingStation.coordinates
        self.title = chargingStation.name
        self.subtitle = chargingStation.maxPower >= 50 ? "Fast Charging" : "Slow Charging"
    }
}
