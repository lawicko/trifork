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
        return result
    }
    
    var body: some View {
        NavigationStack(path: $coordinator.listPath) {
            Picker("Filter", selection: $showFavoritesOnly) {
                Text("All").tag(false)
                Text("Favorites").tag(true)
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
                            ChargingStationRow(chargingStation: station)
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
                Text(chargingStation.maxPower.kilowattsFormatted)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(chargingStation.color)
                    )
            }
        }
        
        private func toggleFavorite(_ station: ChargingStation) {
            station.isFavorite.toggle()
            try? modelContext.save()
        }
    }
}
