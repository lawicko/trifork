//
//  Coordinator.swift
//  Trifork
//
//  Created by Jakub Lawicki on 23.10.2025.
//

import Combine
import SwiftUI

enum Tab: Hashable {
    case map
    case list
}

@MainActor
class Coordinator: ObservableObject {
    @Published var mapPath = NavigationPath()
    @Published var listPath = NavigationPath()
    @Published var selectedTab: Tab = .map

    func navigateToMap() {
        selectedTab = .map
    }

    func navigateToList() {
        selectedTab = .list
    }

    func navigateTo(chargingStation station: ChargingStation, inTab tab: Tab) {
        selectedTab = tab
        switch tab {
        case .map:
            mapPath.append(station)
        case .list:
            listPath.append(station)
        }
    }
}
