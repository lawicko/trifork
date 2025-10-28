//
//  ClusteredMapView.swift
//  Trifork
//
//  Created by Jakub Lawicki on 27.10.2025.
//

import SwiftUI
import MapKit

struct ClusteredMapView: UIViewRepresentable {
    let annotations: [ChargingStationAnnotation]
    var locationService: any LocationService

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "POI")
        mapView.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "Cluster")
        mapView.addAnnotations(annotations)
        mapView.showsUserLocation = true
        mapView.pointOfInterestFilter = .excludingAll
        return mapView
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        uiView.removeAnnotations(uiView.annotations)
        uiView.addAnnotations(annotations)
        if let userLocation = uiView.userLocation.location {
            let region = MKCoordinateRegion(
                center: userLocation.coordinate,
                latitudinalMeters: 2000,
                longitudinalMeters: 2000
            )
            uiView.setRegion(region, animated: true)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let cluster = annotation as? MKClusterAnnotation {
                let view = MKMarkerAnnotationView(annotation: cluster, reuseIdentifier: "Cluster")
                view.markerTintColor = .systemBlue
                view.glyphText = "\(cluster.memberAnnotations.count)"
                return view
            }

            let view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: "POI")
            view.clusteringIdentifier = "evse-cluster"
            view.displayPriority = .defaultHigh
            view.canShowCallout = true
            return view
        }
    }
}
