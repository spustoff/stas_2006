//
//  EventService.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine
import CoreLocation

class EventService: ObservableObject {
    @Published var events: [Event] = []
    @Published var bookmarkedEvents: [Event] = []
    @Published var registeredEvents: [Event] = []
    
    private let userDefaults = UserDefaults.standard
    private let eventsKey = "SavedEvents"
    private let bookmarkedEventsKey = "BookmarkedEvents"
    private let registeredEventsKey = "RegisteredEvents"
    
    init() {
        loadSampleEvents()
        loadEvents()
    }
    
    // MARK: - Event Management
    func addEvent(_ event: Event) {
        events.append(event)
        saveEvents()
    }
    
    func updateEvent(_ event: Event) {
        if let index = events.firstIndex(where: { $0.id == event.id }) {
            events[index] = event
            saveEvents()
        }
    }
    
    func deleteEvent(_ event: Event) {
        events.removeAll { $0.id == event.id }
        bookmarkedEvents.removeAll { $0.id == event.id }
        registeredEvents.removeAll { $0.id == event.id }
        saveEvents()
    }
    
    // MARK: - Event Interaction
    func toggleBookmark(for eventId: UUID) {
        if let index = events.firstIndex(where: { $0.id == eventId }) {
            events[index].isBookmarked.toggle()
            
            if events[index].isBookmarked {
                bookmarkedEvents.append(events[index])
            } else {
                bookmarkedEvents.removeAll { $0.id == eventId }
            }
            
            saveEvents()
        }
    }
    
    func registerForEvent(_ eventId: UUID) {
        if let index = events.firstIndex(where: { $0.id == eventId }) {
            events[index].isRegistered = true
            registeredEvents.append(events[index])
            saveEvents()
        }
    }
    
    func unregisterFromEvent(_ eventId: UUID) {
        if let index = events.firstIndex(where: { $0.id == eventId }) {
            events[index].isRegistered = false
            registeredEvents.removeAll { $0.id == eventId }
            saveEvents()
        }
    }
    
    // MARK: - Event Discovery
    func getUpcomingEvents(limit: Int? = nil) -> [Event] {
        let upcoming = events
            .filter { $0.isUpcoming }
            .sorted { $0.date < $1.date }
        
        if let limit = limit {
            return Array(upcoming.prefix(limit))
        }
        return upcoming
    }
    
    func getTodaysEvents() -> [Event] {
        return events.filter { $0.isToday }
    }
    
    func getEventsThisWeek() -> [Event] {
        let calendar = Calendar.current
        let now = Date()
        let weekRange = calendar.dateInterval(of: .weekOfYear, for: now)
        
        return events.filter { event in
            guard let weekRange = weekRange else { return false }
            return weekRange.contains(event.date)
        }
    }
    
    func getEventsByCategory(_ category: HobbyCategory) -> [Event] {
        return events.filter { $0.category == category }
    }
    
    func getEventsByDifficulty(_ difficulty: DifficultyLevel) -> [Event] {
        return events.filter { $0.difficulty == difficulty }
    }
    
    func getFreeEvents() -> [Event] {
        return events.filter { $0.cost == 0 }
    }
    
    func getNearbyEvents(userLocation: CLLocation, radiusInKm: Double = 50) -> [Event] {
        return events.filter { event in
            guard let eventLat = event.location.latitude,
                  let eventLon = event.location.longitude else { return false }
            
            let eventLocation = CLLocation(latitude: eventLat, longitude: eventLon)
            let distance = userLocation.distance(from: eventLocation) / 1000 // Convert to km
            
            return distance <= radiusInKm
        }
    }
    
    // MARK: - Search and Filter
    func searchEvents(query: String) -> [Event] {
        guard !query.isEmpty else { return events }
        
        return events.filter { event in
            event.title.localizedCaseInsensitiveContains(query) ||
            event.description.localizedCaseInsensitiveContains(query) ||
            event.organizer.localizedCaseInsensitiveContains(query) ||
            event.location.name.localizedCaseInsensitiveContains(query) ||
            event.location.city.localizedCaseInsensitiveContains(query) ||
            event.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
    
    func filterEvents(category: HobbyCategory? = nil,
                     difficulty: DifficultyLevel? = nil,
                     maxCost: Double? = nil,
                     dateRange: DateInterval? = nil,
                     location: String? = nil) -> [Event] {
        return events.filter { event in
            if let category = category, event.category != category { return false }
            if let difficulty = difficulty, event.difficulty != difficulty { return false }
            if let maxCost = maxCost, event.cost > maxCost { return false }
            if let dateRange = dateRange, !dateRange.contains(event.date) { return false }
            if let location = location, !event.location.city.localizedCaseInsensitiveContains(location) { return false }
            return true
        }
    }
    
    // MARK: - Recommendations
    func getRecommendedEvents(for user: User, limit: Int = 5) -> [Event] {
        let userInterests = Set(user.preferences.interests)
        let userSkillLevels = user.skillLevels
        
        let scoredEvents = events.compactMap { event -> (event: Event, score: Double)? in
            guard event.isUpcoming else { return nil }
            
            var score: Double = 0
            
            // Interest match
            if userInterests.contains(event.category) {
                score += 50
            }
            
            // Skill level match
            if let userLevel = userSkillLevels[event.category.rawValue] {
                switch (userLevel, event.difficulty) {
                case (.beginner, .beginner), (.intermediate, .intermediate), (.advanced, .advanced):
                    score += 30
                case (.intermediate, .beginner), (.advanced, .intermediate):
                    score += 15
                default:
                    score -= 10
                }
            }
            
            // Cost preference (prefer free/low cost)
            if event.cost == 0 {
                score += 20
            } else if event.cost < 50 {
                score += 10
            }
            
            // Time preference (prefer events happening soon but not too soon)
            let daysUntilEvent = Calendar.current.dateComponents([.day], from: Date(), to: event.date).day ?? 0
            if daysUntilEvent >= 1 && daysUntilEvent <= 14 {
                score += 15
            } else if daysUntilEvent <= 30 {
                score += 5
            }
            
            // Availability (prefer events with space)
            if !event.isFull {
                score += 10
            }
            
            return (event, score)
        }
        
        return scoredEvents
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0.event }
    }
    
    // MARK: - Data Persistence
    private func saveEvents() {
        if let encoded = try? JSONEncoder().encode(events) {
            userDefaults.set(encoded, forKey: eventsKey)
        }
        
        if let bookmarkedEncoded = try? JSONEncoder().encode(bookmarkedEvents) {
            userDefaults.set(bookmarkedEncoded, forKey: bookmarkedEventsKey)
        }
        
        if let registeredEncoded = try? JSONEncoder().encode(registeredEvents) {
            userDefaults.set(registeredEncoded, forKey: registeredEventsKey)
        }
    }
    
    private func loadEvents() {
        if let data = userDefaults.data(forKey: eventsKey),
           let decoded = try? JSONDecoder().decode([Event].self, from: data) {
            self.events = decoded
        }
        
        if let bookmarkedData = userDefaults.data(forKey: bookmarkedEventsKey),
           let decodedBookmarked = try? JSONDecoder().decode([Event].self, from: bookmarkedData) {
            self.bookmarkedEvents = decodedBookmarked
        }
        
        if let registeredData = userDefaults.data(forKey: registeredEventsKey),
           let decodedRegistered = try? JSONDecoder().decode([Event].self, from: registeredData) {
            self.registeredEvents = decodedRegistered
        }
    }
    
    // MARK: - Sample Data
    private func loadSampleEvents() {
        let calendar = Calendar.current
        let now = Date()
        
        events = [
            Event(
                title: "Beginner Photography Workshop",
                description: "Learn the basics of digital photography including composition, lighting, and camera settings. Perfect for beginners who want to improve their photography skills.",
                category: .photography,
                date: calendar.date(byAdding: .day, value: 3, to: now) ?? now,
                endDate: calendar.date(byAdding: .hour, value: 3, to: calendar.date(byAdding: .day, value: 3, to: now) ?? now),
                location: EventLocation(
                    name: "Community Arts Center",
                    address: "123 Main Street",
                    city: "San Francisco",
                    state: "CA",
                    zipCode: "94102",
                    latitude: 37.7749,
                    longitude: -122.4194
                ),
                organizer: "SF Photography Club",
                maxParticipants: 15,
                currentParticipants: 8,
                cost: 45.00,
                difficulty: .beginner,
                tags: ["photography", "beginner", "workshop", "hands-on"],
                imageNames: ["workshop1"],
                requirements: ["Bring your own camera or smartphone"],
                whatToBring: ["Camera", "Notebook", "Comfortable shoes"],
                contactInfo: ContactInfo(
                    email: "info@sfphotoclub.com",
                    phone: "(555) 123-4567",
                    website: "www.sfphotoclub.com",
                    socialMedia: ["instagram": "@sfphotoclub"]
                )
            ),
            Event(
                title: "Urban Gardening Meetup",
                description: "Join fellow gardening enthusiasts to share tips, trade plants, and learn about sustainable urban gardening practices.",
                category: .gardening,
                date: calendar.date(byAdding: .day, value: 5, to: now) ?? now,
                endDate: calendar.date(byAdding: .hour, value: 2, to: calendar.date(byAdding: .day, value: 5, to: now) ?? now),
                location: EventLocation(
                    name: "Golden Gate Park",
                    address: "501 Stanyan Street",
                    city: "San Francisco",
                    state: "CA",
                    zipCode: "94117",
                    latitude: 37.7694,
                    longitude: -122.4862
                ),
                organizer: "Green Thumb Society",
                maxParticipants: 25,
                currentParticipants: 12,
                cost: 0.00,
                difficulty: .beginner,
                tags: ["gardening", "sustainable", "community", "outdoor"],
                imageNames: ["gardening_meetup1"],
                requirements: ["Interest in gardening"],
                whatToBring: ["Water bottle", "Sun hat", "Plants to trade (optional)"],
                contactInfo: ContactInfo(
                    email: "hello@greenthumbsf.org",
                    phone: nil,
                    website: "www.greenthumbsf.org",
                    socialMedia: ["facebook": "GreenThumbSF"]
                )
            ),
            Event(
                title: "Watercolor Painting Class",
                description: "Explore the beautiful medium of watercolor painting in this hands-on class. All skill levels welcome.",
                category: .arts,
                date: calendar.date(byAdding: .day, value: 7, to: now) ?? now,
                endDate: calendar.date(byAdding: .hour, value: 2, to: calendar.date(byAdding: .day, value: 7, to: now) ?? now),
                location: EventLocation(
                    name: "Art Studio Collective",
                    address: "456 Valencia Street",
                    city: "San Francisco",
                    state: "CA",
                    zipCode: "94110",
                    latitude: 37.7599,
                    longitude: -122.4204
                ),
                organizer: "Maria Rodriguez",
                maxParticipants: 12,
                currentParticipants: 9,
                cost: 35.00,
                difficulty: .beginner,
                tags: ["art", "painting", "watercolor", "creative"],
                imageNames: ["watercolor_class1"],
                requirements: ["No experience necessary"],
                whatToBring: ["Apron or old clothes"],
                contactInfo: ContactInfo(
                    email: "maria@artstudiocollective.com",
                    phone: "(555) 987-6543",
                    website: nil,
                    socialMedia: ["instagram": "@maria_watercolors"]
                )
            ),
            Event(
                title: "Rock Climbing for Beginners",
                description: "Learn the basics of indoor rock climbing with certified instructors. All equipment provided.",
                category: .sports,
                date: calendar.date(byAdding: .day, value: 10, to: now) ?? now,
                endDate: calendar.date(byAdding: .hour, value: 2, to: calendar.date(byAdding: .day, value: 10, to: now) ?? now),
                location: EventLocation(
                    name: "Mission Cliffs",
                    address: "2295 Harrison Street",
                    city: "San Francisco",
                    state: "CA",
                    zipCode: "94110",
                    latitude: 37.7599,
                    longitude: -122.4194
                ),
                organizer: "Mission Cliffs Staff",
                maxParticipants: 8,
                currentParticipants: 5,
                cost: 25.00,
                difficulty: .beginner,
                tags: ["climbing", "fitness", "beginner", "indoor"],
                imageNames: ["climbing_class1"],
                requirements: ["Must be 14 or older", "Waiver required"],
                whatToBring: ["Athletic clothes", "Water bottle"],
                contactInfo: ContactInfo(
                    email: "info@missioncliffs.com",
                    phone: "(555) 456-7890",
                    website: "www.missioncliffs.com",
                    socialMedia: ["instagram": "@missioncliffs"]
                )
            ),
            Event(
                title: "Sourdough Bread Making Workshop",
                description: "Learn the ancient art of sourdough bread making from starter to finished loaf. Take home your own starter!",
                category: .cooking,
                date: calendar.date(byAdding: .day, value: 12, to: now) ?? now,
                endDate: calendar.date(byAdding: .hour, value: 4, to: calendar.date(byAdding: .day, value: 12, to: now) ?? now),
                location: EventLocation(
                    name: "The Cooking School",
                    address: "789 Market Street",
                    city: "San Francisco",
                    state: "CA",
                    zipCode: "94103",
                    latitude: 37.7849,
                    longitude: -122.4094
                ),
                organizer: "Chef Antoine Dubois",
                maxParticipants: 10,
                currentParticipants: 7,
                cost: 75.00,
                difficulty: .intermediate,
                tags: ["cooking", "bread", "sourdough", "hands-on"],
                imageNames: ["bread_workshop1"],
                requirements: ["Basic cooking knowledge helpful"],
                whatToBring: ["Apron", "Container for starter"],
                contactInfo: ContactInfo(
                    email: "antoine@thecookingschoolsf.com",
                    phone: "(555) 234-5678",
                    website: "www.thecookingschoolsf.com",
                    socialMedia: ["instagram": "@chef_antoine_sf"]
                )
            )
        ]
    }
}
