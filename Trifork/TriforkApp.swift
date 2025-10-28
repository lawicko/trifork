//
//  TriforkApp.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import SwiftData
import SwiftUI

@main
struct TriforkApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: ViewModel(
                dataService: DefaultDataService(),
                locationService: DefaultLocationService()
            ))
        }
        .modelContainer(for: ChargingStation.self)
    }
}
