//
//  ListView.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import CoreLocation
import SwiftData
import SwiftUI

@MainActor
struct ListView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var coordinator: Coordinator
    @Query(sort: [SortDescriptor(\ChargingStation.maxPower, order: .reverse)]) var chargingStations: [ChargingStation]
    @ObservedObject var viewModel: ViewModel
    @State private var searchText = ""
    @State private var showFavoritesOnly = false
    @State private var sortingMode: SortingMode = .maxPower
    
    enum SortingMode: String, CaseIterable, Identifiable {
        case distance = "Distance"
        case maxPower = "Max Power"
        
        var id: String { rawValue }
    }
    
    private var filteredStations: [ChargingStation] {
        var result = chargingStations
        if showFavoritesOnly {
            result = result.filter { $0.isFavorite }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.id.localizedCaseInsensitiveContains(searchText)
            }
        }
        return sortStations(result)
    }
    
    private func sortStations(_ stations: [ChargingStation]) -> [ChargingStation] {
        switch sortingMode {
        case .distance:
            let userLocation = viewModel.locationService.location
            return stations.sorted {
                $0.coordinates.distance(to: userLocation) < $1.coordinates.distance(to: userLocation)
            }
            
        case .maxPower:
            return stations.sorted { $0.maxPower > $1.maxPower }
        }
    }
    
    var body: some View {
        NavigationStack(path: $coordinator.listPath) {
            Picker("Filter", selection: $showFavoritesOnly) {
                Text("All").tag(false)
                Text("Favorites").tag(true)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            Picker("Sort by", selection: $sortingMode) {
                ForEach(SortingMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            List {
                Section(
                    header: LastUpdatedView(lastUpdated: viewModel.lastUpdated),
                    footer: LastUpdatedView(lastUpdated: viewModel.lastUpdated)
                ) {
                    ForEach(filteredStations) { station in
                        NavigationLink(value: station) {
                            ChargingStationRow(
                                chargingStation: station,
                                distance: station.coordinates.distance(to: viewModel.locationService.location)
                            )
                        }
                    }
                }
            }
            .searchable(text: $searchText)
            .refreshable {
                await viewModel.syncChargingStationsIfNeeded(context: modelContext)
            }
            .navigationTitle("Charging Stations List")
            .navigationDestination(for: ChargingStation.self) { chargingStation in
                Text(chargingStation.id)
                Text(String(chargingStation.maxPower))
                Text(chargingStation.availability.rawValue)
            }
        }
    }
    
    private struct LastUpdatedView: View {
        let lastUpdated: Date
        var body: some View {
            Text("Last updated on \(dateFormatter.string(from: lastUpdated))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private struct ChargingStationRow: View {
        @Environment(\.modelContext) private var modelContext
        let chargingStation: ChargingStation
        let distance: Double
        
        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(chargingStation.name)
                        .font(.headline)
                    Text(chargingStation.id)
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                Spacer()
                Button {
                    toggleFavorite(chargingStation)
                } label: {
                    Image(systemName: chargingStation.isFavorite ? "star.fill" : "star")
                        .foregroundColor(chargingStation.isFavorite ? .yellow : .gray)
                }
                .buttonStyle(.plain)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(chargingStation.maxPower.kilowattsFormatted)
                        .padding(8)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(chargingStation.color)
                        )
                    Text("\(distance.formatted(.number.precision(.fractionLength(0)))) m")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        
        private func toggleFavorite(_ station: ChargingStation) {
            station.isFavorite.toggle()
            try? modelContext.save()
        }
    }
}
