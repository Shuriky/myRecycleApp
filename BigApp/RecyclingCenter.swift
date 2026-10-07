//
//  RecyclingCenter.swift
//  BigApp
//
//  Created by Hoang Do on 7/10/2026.
//

import Foundation
import MapKit
import CoreLocation

struct RecyclingCenter: Identifiable {
    let id = UUID()

    let name: String
    let address: String
    let coordinate: CLLocationCoordinate2D
    let distance: CLLocationDistance
    let mapItem: MKMapItem

    var formattedDistance: String {
        if distance < 1000 {
            return "\(Int(distance)) m away"
        }

        return String(
            format: "%.1f km away",
            distance / 1000
        )
    }
}
