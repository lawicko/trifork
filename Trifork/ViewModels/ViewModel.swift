//
//  ViewModel.swift
//  Trifork
//
//  Created by Jakub Lawicki on 24.10.2025.
//

import Combine
import CoreLocation
import MapKit
import OSLog
import SwiftData
import SwiftUI

fileprivate let logger = Logger(subsystem: "jl.Trifork", category: "ViewModel")

fileprivate let lastUpdateKey = "Trifork.lastUpdated"

@MainActor
final class ViewModel: ObservableObject {
    private let dataService: any DataService
    let locationService: any LocationService
    @Published private(set) var lastUpdated: Date = Date()
    @Published private(set) var isLoading: Bool = false
    var cameraPositionBinding: Binding<MapCameraPosition> {
        Binding(
            get: { self.locationService.cameraPosition },
            set: { _ in }
        )
    }
    private var cancellables = Set<AnyCancellable>()
    
    init(dataService: any DataService, locationService: any LocationService) {
        self.dataService = dataService
        self.locationService = locationService
        if let saved = UserDefaults.standard.object(forKey: lastUpdateKey) as? Date {
            self.lastUpdated = saved
        }
    }
    
    
    func startPolling(context: ModelContext) {
        stopPolling()
        let interval = UserDefaults.standard.double(forKey: "polling_interval")
        let pollingInterval = interval > 0 ? interval : 15
        logger.info("Polling interval from UserDefaults: \(pollingInterval)")
        Timer.publish(every: pollingInterval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                Task {
                    await self?.syncChargingStationsIfNeeded(context: context)
                }
            }
            .store(in: &cancellables)
    }
    
    func stopPolling() {
        cancellables.removeAll()
    }
    
    func syncChargingStationsIfNeeded(context: ModelContext) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let result = try await fetchChargingStationsFromNetwork()
            
            for chargingStationDTO in result.stations {
                try context.upsertChargingStation(ChargingStation(from: chargingStationDTO))
            }
            try context.save()
            lastUpdated = result.timestamp
            UserDefaults.standard.set(lastUpdated, forKey: lastUpdateKey)
        } catch {
            logger.error("Sync failed: \(error)")
        }
    }
    
    private func fetchChargingStationsFromNetwork() async throws -> (stations: [ChargingStationDTO], timestamp: Date) {
        return try await dataService.fetchChargingStations(inRadiusOf: 1000, ofPosition: locationService.location)
    }
    
    deinit {
        Task { @MainActor [weak self] in
            self?.stopPolling()
        }
    }
}
