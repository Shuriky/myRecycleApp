//
//  RecyclingCenterSearchService.swift
//  BigApp
//
//  Created by Hoang Do on 7/10/2026.
//

import Foundation
import MapKit
import CoreLocation

struct RecyclingCenterSearchService {

    private static let searchRadiusMeters: CLLocationDistance = 15000

    func searchNearby(
        from userLocation: CLLocation
    ) async -> [RecyclingCenter] {

        let searchRegion = MKCoordinateRegion(
            center: userLocation.coordinate,
            latitudinalMeters: Self.searchRadiusMeters * 2,
            longitudinalMeters: Self.searchRadiusMeters * 2
        )

        let searchTerms = [
            "recycling centre",
            "resource recovery centre",
            "waste transfer station"
        ]

        var allItems: [MKMapItem] = []

        for term in searchTerms {

            let request = MKLocalSearch.Request()

            request.naturalLanguageQuery = term
            request.region = searchRegion

            do {
                let search = MKLocalSearch(request: request)
                let response = try await search.start()

                allItems.append(contentsOf: response.mapItems)

            } catch {
                print(
                    "Search failed for \(term):",
                    error.localizedDescription
                )
            }
        }

        let uniqueItems = removeDuplicates(
            from: allItems
        )

        let centers = uniqueItems.map { item in

            let coordinate =
                item.location.coordinate

            let centerLocation = CLLocation(
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )

            let distance = userLocation.distance(
                from: centerLocation
            )

            return RecyclingCenter(
                name: item.name ?? "Recycling Centre",
                address: formattedAddress(
                    from: item
                ),
                coordinate: coordinate,
                distance: distance,
                mapItem: item
            )
        }

        return centers
            .filter { $0.distance <= Self.searchRadiusMeters }
            .sorted { $0.distance < $1.distance }
    }

    private func removeDuplicates(
        from items: [MKMapItem]
    ) -> [MKMapItem] {

        var result: [MKMapItem] = []

        for item in items {

            let alreadyExists = result.contains { existingItem in

                guard
                    let firstName =
                        existingItem.name?.lowercased(),
                    let secondName =
                        item.name?.lowercased()
                else {
                    return false
                }

                let firstLocation =
                    existingItem.location

                let secondLocation =
                    item.location

                let distance =
                    firstLocation.distance(
                        from: secondLocation
                    )

                return firstName == secondName &&
                    distance < 100
            }

            if !alreadyExists {
                result.append(item)
            }
        }

        return result
    }

    private func formattedAddress(
        from item: MKMapItem
    ) -> String {

        let placemark = item.placemark

        let street = [
            placemark.subThoroughfare,
            placemark.thoroughfare
        ]
            .compactMap { $0 }
            .joined(separator: " ")

        let suburb = placemark.locality

        let state =
            placemark.administrativeArea

        let postcode =
            placemark.postalCode

        let secondLine = [
            suburb,
            state,
            postcode
        ]
            .compactMap { $0 }
            .joined(separator: " ")

        return [
            street,
            secondLine
        ]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}
