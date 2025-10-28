//
//  ContentView.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import CoreLocation
import OSLog
import SwiftData
import SwiftUI

fileprivate let logger = Logger(subsystem: "jl.Trifork", category: "ContentView")

@MainActor
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: [SortDescriptor(\ChargingStation.maxPower, order: .reverse)]) var chargingStations: [ChargingStation]
    @StateObject private var coordinator = Coordinator()
    @StateObject var viewModel: ViewModel
    
    var body: some View {
        ZStack {
            TabView(selection: $coordinator.selectedTab) {
                MapView(viewModel: viewModel)
                    .tabItem {
                        Label("Map", systemImage: "map")
                    }
                    .tag(Tab.map)
                ListView(viewModel: viewModel)
                    .tabItem {
                        Label("List", systemImage: "list.bullet")
                    }
                    .tag(Tab.list)
            }
            if viewModel.isLoading {
                ProgressView("Loading...")
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color(.systemBackground)))
                    .shadow(radius: 5)
            }
        }
        .environmentObject(coordinator)
        .task {
            await viewModel.syncChargingStationsIfNeeded(context: modelContext)
        }
        .onChange(of: scenePhase) { _, new in
            switch new {
            case .background:
                viewModel.stopPolling()
            case .active:
                viewModel.startPolling(context: modelContext)
            default:
                break
            }
        }
    }
}

#Preview {
    let dataService = MockDataService()
    let locationService = DefaultLocationService()
    let viewModel = ViewModel(
        dataService: dataService,
        locationService: locationService
    )
    ContentView(viewModel: viewModel)
        .modelContainer(for: ChargingStation.self, inMemory: true)
}
