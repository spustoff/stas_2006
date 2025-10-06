//
//  Event.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import CoreLocation

struct Event: Identifiable, Codable {
    let id = UUID()
    let title: String
    let description: String
    let category: HobbyCategory
    let date: Date
    let endDate: Date?
    let location: EventLocation
    let organizer: String
    let maxParticipants: Int?
    let currentParticipants: Int
    let cost: Double
    let difficulty: DifficultyLevel
    let tags: [String]
    let imageNames: [String]
    let requirements: [String]
    let whatToBring: [String]
    let contactInfo: ContactInfo
    
    // User interaction
    var isBookmarked: Bool = false
    var isRegistered: Bool = false
    var userRating: Double?
    
    var isFull: Bool {
        guard let maxParticipants = maxParticipants else { return false }
        return currentParticipants >= maxParticipants
    }
    
    var isUpcoming: Bool {
        date > Date()
    }
    
    var isPast: Bool {
        let endTime = endDate ?? date.addingTimeInterval(3600) // Default 1 hour if no end date
        return endTime < Date()
    }
    
    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    var formattedCost: String {
        if cost == 0 {
            return "Free"
        } else {
            return String(format: "$%.2f", cost)
        }
    }
}

struct EventLocation: Codable {
    let name: String
    let address: String
    let city: String
    let state: String
    let zipCode: String
    let latitude: Double?
    let longitude: Double?
    
    var fullAddress: String {
        return "\(address), \(city), \(state) \(zipCode)"
    }
    
    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
}

struct ContactInfo: Codable {
    let email: String?
    let phone: String?
    let website: String?
    let socialMedia: [String: String] // platform: handle
}

enum EventType: String, CaseIterable, Codable {
    case workshop = "Workshop"
    case meetup = "Meetup"
    case competition = "Competition"
    case exhibition = "Exhibition"
    case `class` = "Class"
    case conference = "Conference"
    case festival = "Festival"
    case volunteer = "Volunteer"
    
    var iconName: String {
        switch self {
        case .workshop: return "hammer.fill"
        case .meetup: return "person.3.fill"
        case .competition: return "trophy.fill"
        case .exhibition: return "eye.fill"
        case .`class`: return "graduationcap.fill"
        case .conference: return "mic.fill"
        case .festival: return "party.popper.fill"
        case .volunteer: return "heart.fill"
        }
    }
}
