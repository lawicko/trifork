//
//  MapView.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import MapKit
import OSLog
import SwiftData
import SwiftUI

fileprivate let logger = Logger(subsystem: "jl.Trifork", category: "ViewModel")

@MainActor
struct MapView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var coordinator: Coordinator
    @Query(sort: [SortDescriptor(\ChargingStation.maxPower, order: .reverse)]) var chargingStations: [ChargingStation]
    @ObservedObject var viewModel: ViewModel
    @State private var selectedStation: ChargingStation?
    
    var body: some View {
//        ClusteredMapView(annotations: chargingStations.map({ station in
//            ChargingStationAnnotation(chargingStation: station)
//        }), locationService: viewModel.locationService)
//        .edgesIgnoringSafeArea(.all)
        Map(position: viewModel.cameraPositionBinding, selection: $selectedStation) {
            MapCircle(center: viewModel.locationService.location, radius: CLLocationDistance(1000))
                .foregroundStyle((Color(hex: "#2c3a42") ?? .clear).opacity(0.10))
                .mapOverlayLevel(level: .aboveLabels)
            ForEach(chargingStations) { station in
                Annotation(station.name, coordinate: station.coordinates) {
                    ChargingStationAnnotationView(station: station)
                }
                .tag(station)
            }
        }
        .mapControls {
            MapUserLocationButton()
        }
    }
    
    private struct ChargingStationAnnotationView: View {
        let station: ChargingStation

        var body: some View {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(station.color)
                Image(systemName: station.maxPower >= 50 ? "ev.charger.fill" : "powerplug.portrait.fill")
                    .padding(6)
            }
            .padding()
        }
    }
}
