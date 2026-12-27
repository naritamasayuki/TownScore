import SwiftUI
import MapKit

/// 避難場所ピン用のカスタムアノテーション
final class EvacuationSiteAnnotation: NSObject, MKAnnotation {
    let coordinate: CLLocationCoordinate2D
    let title: String?
    let subtitle: String?

    init(site: EvacuationSite) {
        self.coordinate = site.coordinate
        self.title = site.name
        self.subtitle = String(format: String(localized: "map.evacuation_distance_format"), Int(site.distanceMeters))
    }
}

/// 国土交通省「重ねるハザードマップ」タイルと避難場所ピンを重ね合わせ表示できる地図ビュー
struct HazardMapView: UIViewRepresentable {
    let centerCoordinate: CLLocationCoordinate2D
    let selectedHazard: HazardType
    let areaTitle: String
    var evacuationSites: [EvacuationSite] = []
    var showEvacuationSites: Bool = false
    var onTapCoordinate: ((CLLocationCoordinate2D) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(onTapCoordinate: onTapCoordinate)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.showsScale = true
        mapView.showsCompass = true

        let tapRecognizer = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleMapTap(_:))
        )
        tapRecognizer.cancelsTouchesInView = false
        mapView.addGestureRecognizer(tapRecognizer)

        let region = MKCoordinateRegion(
            center: centerCoordinate,
            latitudinalMeters: 1600,
            longitudinalMeters: 1600
        )
        mapView.setRegion(region, animated: false)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.onTapCoordinate = onTapCoordinate
        let coordinateChanged = context.coordinator.lastCoordinate?.latitude != centerCoordinate.latitude
            || context.coordinator.lastCoordinate?.longitude != centerCoordinate.longitude

        if coordinateChanged {
            let region = MKCoordinateRegion(
                center: centerCoordinate,
                latitudinalMeters: 1600,
                longitudinalMeters: 1600
            )
            mapView.setRegion(region, animated: true)
            context.coordinator.lastCoordinate = centerCoordinate
        }

        let siteIDs = showEvacuationSites ? evacuationSites.map(\.id) : []
        if coordinateChanged || context.coordinator.lastEvacuationSiteIDs != siteIDs {
            context.coordinator.lastEvacuationSiteIDs = siteIDs
            mapView.removeAnnotations(mapView.annotations)

            let centerAnnotation = MKPointAnnotation()
            centerAnnotation.coordinate = centerCoordinate
            centerAnnotation.title = areaTitle
            mapView.addAnnotation(centerAnnotation)

            if showEvacuationSites {
                let siteAnnotations = evacuationSites.map { EvacuationSiteAnnotation(site: $0) }
                mapView.addAnnotations(siteAnnotations)
            }
        }

        if context.coordinator.currentHazard != selectedHazard {
            context.coordinator.currentHazard = selectedHazard
            mapView.removeOverlays(mapView.overlays)

            if let template = selectedHazard.tileURLTemplate {
                let overlay = MKTileOverlay(urlTemplate: template)
                overlay.canReplaceMapContent = false
                overlay.minimumZ = selectedHazard.minimumZoomLevel
                overlay.maximumZ = selectedHazard.maximumZoomLevel
                mapView.addOverlay(overlay, level: .aboveRoads)
            }
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var lastCoordinate: CLLocationCoordinate2D?
        var currentHazard: HazardType = .none
        var lastEvacuationSiteIDs: [UUID] = []
        var onTapCoordinate: ((CLLocationCoordinate2D) -> Void)?

        init(onTapCoordinate: ((CLLocationCoordinate2D) -> Void)?) {
            self.onTapCoordinate = onTapCoordinate
        }

        @objc func handleMapTap(_ recognizer: UITapGestureRecognizer) {
            guard recognizer.state == .ended,
                  let mapView = recognizer.view as? MKMapView else { return }
            let point = recognizer.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
            onTapCoordinate?(coordinate)
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let tileOverlay = overlay as? MKTileOverlay {
                let renderer = MKTileOverlayRenderer(tileOverlay: tileOverlay)
                renderer.alpha = 0.65
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if let siteAnnotation = annotation as? EvacuationSiteAnnotation {
                let identifier = "EvacuationSiteMarker"
                let view = (mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView)
                    ?? MKMarkerAnnotationView(annotation: siteAnnotation, reuseIdentifier: identifier)
                view.annotation = siteAnnotation
                view.markerTintColor = .systemGreen
                view.glyphImage = UIImage(systemName: "figure.run")
                view.canShowCallout = true
                return view
            }
            return nil
        }
    }
}
