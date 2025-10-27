import Foundation
import CoreLocation

// We can define a custom error to be more specific about permission issues.
enum LocationError: LocalizedError {
    case authorizationDenied
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            return "Location access was denied. Please enable it for this app in Settings."
        case .unknown:
            return "An unknown error occurred while fetching the location."
        }
    }
}

// This helper will make the console output easier to read.
extension CLAuthorizationStatus: CustomStringConvertible {
    public var description: String {
        switch self {
        case .notDetermined: return "notDetermined"
        case .restricted: return "restricted"
        case .denied: return "denied"
        case .authorizedAlways: return "authorizedAlways"
        case .authorizedWhenInUse: return "authorizedWhenInUse"
        @unknown default: return "unknown"
        }
    }
}

class LocationManager: NSObject {
    private let manager = CLLocationManager()
    private var completion: ((Result<CLLocation, Error>) -> Void)?

    override init() {
        super.init()
        print("[LocationManager] Initialized.")
        manager.delegate = self
    }

    public func requestLocation(completion: @escaping (Result<CLLocation, Error>) -> Void) {
        print("[LocationManager] requestLocation called.")
        self.completion = completion
        
        let status = manager.authorizationStatus
        print("[LocationManager] Current authorization status is: \(status)")
        
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            print("[LocationManager] Already authorized. Requesting location.")
            // Using a more robust method for background fetches.
            manager.startUpdatingLocation()
        case .notDetermined:
            print("[LocationManager] Status is notDetermined. Requesting authorization.")
            manager.requestAlwaysAuthorization()
        case .denied, .restricted:
            print("[LocationManager] Status is denied or restricted. Failing with error.")
            completion(.failure(LocationError.authorizationDenied))
            self.completion = nil
        @unknown default:
            print("[LocationManager] Unknown authorization status. Failing with error.")
            completion(.failure(LocationError.unknown))
            self.completion = nil
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        print("[LocationManager] Delegate: didUpdateLocations.")
        guard let location = locations.first else { return }
        
        // We got a location, stop further updates and complete the request.
        manager.stopUpdatingLocation()
        completion?(.success(location))
        completion = nil
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("[LocationManager] Delegate: didFailWithError: \(error.localizedDescription)")

        // Stop trying to get a location and complete with the error.
        manager.stopUpdatingLocation()
        completion?(.failure(error))
        completion = nil
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        print("[LocationManager] Delegate: locationManagerDidChangeAuthorization. New status is \(status)")
        
        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            print("[LocationManager] Authorization granted. Requesting location.")
            // The completion handler is still set from the original request, so we can
            // now proceed to get the location.
            manager.startUpdatingLocation()
        case .denied, .restricted:
            print("[LocationManager] Authorization denied by user.")
            completion?(.failure(LocationError.authorizationDenied))
            completion = nil
        case .notDetermined:
            print("[LocationManager] Authorization changed, but is still notDetermined.")
            break
        @unknown default:
            completion?(.failure(LocationError.unknown))
            completion = nil
        }
    }
}
