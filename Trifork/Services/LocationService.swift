//
//  LocationService.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import Foundation
import Combine
import CoreLocation
import MapKit
import SwiftUI

protocol LocationService {
    var cameraPosition: MapCameraPosition { get }
    var location: CLLocationCoordinate2D { get }
}

class DefaultLocationService: NSObject, LocationService, ObservableObject, CLLocationManagerDelegate {
    @Published var cameraPosition = MapCameraPosition.region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 47.388714, longitude: 8.483130), // Default to Zurich
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    )
    @Published var location: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 47.388714, longitude: 8.483130) // Default to Altstetten
    private let manager = CLLocationManager()
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else { return }
        Task { @MainActor in
//            self.location = .triforkOerlikon
            self.location = location.coordinate
            self.cameraPosition = .region(MKCoordinateRegion(
//                center: .triforkOerlikon,
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
            )
        }
    }
}

