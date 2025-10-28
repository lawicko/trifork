//
//  FeatureCollectionDTO.swift
//  Trifork
//
//  Created by Jakub Lawicki on 26.10.2025.
//

import Foundation

struct FeatureCollectionDTO: Decodable {
    let features: [ChargingStationDTO]
    let timeStamp: String
}
