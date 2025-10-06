//
//  EventsViewModel.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine
import CoreLocation

class EventsViewModel: ObservableObject {
    @Published var allEvents: [Event] = []
    @Published var filteredEvents: [Event] = []
    @Published var upcomingEvents: [Event] = []
    @Published var todaysEvents: [Event] = []
    @Published var thisWeekEvents: [Event] = []
    @Published var bookmarkedEvents: [Event] = []
    @Published var registeredEvents: [Event] = []
    @Published var selectedFilter: EventFilter = .upcoming
    @Published var selectedCategory: HobbyCategory?
    @Published var selectedDifficulty: DifficultyLevel?
    @Published var maxCost: Double?
    @Published var searchText: String = ""
    @Published var showingFilters: Bool = false
    @Published var userLocation: CLLocation?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let eventService: EventService
    private let userService: UserService
    private var cancellables = Set<AnyCancellable>()
    
    init(eventService: EventService, userService: UserService) {
        self.eventService = eventService
        self.userService = userService
        
        setupBindings()
        loadEventsData()
    }
    
    private func setupBindings() {
        eventService.$events
            .assign(to: \.allEvents, on: self)
            .store(in: &cancellables)
        
        eventService.$bookmarkedEvents
            .assign(to: \.bookmarkedEvents, on: self)
            .store(in: &cancellables)
        
        eventService.$registeredEvents
            .assign(to: \.registeredEvents, on: self)
            .store(in: &cancellables)
        
        // Set up filtering pipeline
        Publishers.CombineLatest(
            Publishers.CombineLatest4($allEvents, $selectedFilter, $selectedCategory, $selectedDifficulty),
            Publishers.CombineLatest3($maxCost, $searchText.debounce(for: .milliseconds(300), scheduler: RunLoop.main), $userLocation)
        )
        .map { [weak self] (eventsAndFilters, filterParams) in
            self?.applyFilters(
                events: eventsAndFilters.0,
                filter: eventsAndFilters.1,
                category: eventsAndFilters.2,
                difficulty: eventsAndFilters.3,
                maxCost: filterParams.0,
                searchText: filterParams.1,
                userLocation: filterParams.2
            ) ?? []
        }
        .assign(to: \.filteredEvents, on: self)
        .store(in: &cancellables)
    }
    
    private func loadEventsData() {
        isLoading = true
        errorMessage = nil
        
        upcomingEvents = eventService.getUpcomingEvents()
        todaysEvents = eventService.getTodaysEvents()
        thisWeekEvents = eventService.getEventsThisWeek()
        
        isLoading = false
    }
    
    private func applyFilters(events: [Event], filter: EventFilter, 
                            category: HobbyCategory?, difficulty: DifficultyLevel?,
                            maxCost: Double?, searchText: String, 
                            userLocation: CLLocation?) -> [Event] {
        var filtered = events
        
        // Apply search filter
        if !searchText.isEmpty {
            filtered = eventService.searchEvents(query: searchText)
        }
        
        // Apply category filter
        if let category = category {
            filtered = filtered.filter { $0.category == category }
        }
        
        // Apply difficulty filter
        if let difficulty = difficulty {
            filtered = filtered.filter { $0.difficulty == difficulty }
        }
        
        // Apply cost filter
        if let maxCost = maxCost {
            filtered = filtered.filter { $0.cost <= maxCost }
        }
        
        // Apply main filter
        switch filter {
        case .upcoming:
            filtered = filtered.filter { $0.isUpcoming }.sorted { $0.date < $1.date }
        case .today:
            filtered = filtered.filter { $0.isToday }
        case .thisWeek:
            let calendar = Calendar.current
            let weekRange = calendar.dateInterval(of: .weekOfYear, for: Date())
            filtered = filtered.filter { event in
                guard let weekRange = weekRange else { return false }
                return weekRange.contains(event.date)
            }
        case .free:
            filtered = filtered.filter { $0.cost == 0 }
        case .nearby:
            if let userLocation = userLocation {
                filtered = eventService.getNearbyEvents(userLocation: userLocation)
            }
        case .bookmarked:
            filtered = bookmarkedEvents
        case .registered:
            filtered = registeredEvents
        case .past:
            filtered = filtered.filter { $0.isPast }.sorted { $0.date > $1.date }
        }
        
        return filtered
    }
    
    func toggleBookmark(for eventId: UUID) {
        eventService.toggleBookmark(for: eventId)
    }
    
    func registerForEvent(_ eventId: UUID) {
        eventService.registerForEvent(eventId)
    }
    
    func unregisterFromEvent(_ eventId: UUID) {
        eventService.unregisterFromEvent(eventId)
    }
    
    func getEventsByCategory(_ category: HobbyCategory) -> [Event] {
        return eventService.getEventsByCategory(category)
    }
    
    func getEventsByDifficulty(_ difficulty: DifficultyLevel) -> [Event] {
        return eventService.getEventsByDifficulty(difficulty)
    }
    
    func getFreeEvents() -> [Event] {
        return eventService.getFreeEvents()
    }
    
    func getRecommendedEvents() -> [Event] {
        guard let user = userService.currentUser else {
            return Array(upcomingEvents.shuffled().prefix(5))
        }
        return eventService.getRecommendedEvents(for: user)
    }
    
    func getNearbyEvents() -> [Event] {
        guard let location = userLocation else { return [] }
        return eventService.getNearbyEvents(userLocation: location)
    }
    
    func clearFilters() {
        selectedCategory = nil
        selectedDifficulty = nil
        maxCost = nil
        searchText = ""
        selectedFilter = .upcoming
    }
    
    func hasActiveFilters() -> Bool {
        return selectedCategory != nil || 
               selectedDifficulty != nil || 
               maxCost != nil ||
               !searchText.isEmpty ||
               selectedFilter != .upcoming
    }
    
    func getFilterSummary() -> String {
        var filters: [String] = []
        
        if selectedFilter != .upcoming {
            filters.append(selectedFilter.rawValue)
        }
        
        if let category = selectedCategory {
            filters.append(category.rawValue)
        }
        
        if let difficulty = selectedDifficulty {
            filters.append(difficulty.rawValue)
        }
        
        if let maxCost = maxCost {
            filters.append("Under $\(Int(maxCost))")
        }
        
        if !searchText.isEmpty {
            filters.append("'\(searchText)'")
        }
        
        if filters.isEmpty {
            return "Upcoming Events"
        } else {
            return filters.joined(separator: " • ")
        }
    }
    
    func refreshData() {
        loadEventsData()
    }
    
    func updateUserLocation(_ location: CLLocation) {
        userLocation = location
    }
    
    func getEventStats() -> EventStats {
        let totalEvents = allEvents.count
        let upcomingCount = upcomingEvents.count
        let freeEventsCount = allEvents.filter { $0.cost == 0 }.count
        let registeredCount = registeredEvents.count
        
        let categoryDistribution = Dictionary(grouping: allEvents, by: { $0.category })
            .mapValues { $0.count }
        
        let difficultyDistribution = Dictionary(grouping: allEvents, by: { $0.difficulty })
            .mapValues { $0.count }
        
        let averageCost = allEvents.isEmpty ? 0 : allEvents.map { $0.cost }.reduce(0, +) / Double(allEvents.count)
        
        return EventStats(
            totalEvents: totalEvents,
            upcomingEvents: upcomingCount,
            freeEvents: freeEventsCount,
            registeredEvents: registeredCount,
            averageCost: averageCost,
            categoryDistribution: categoryDistribution,
            difficultyDistribution: difficultyDistribution
        )
    }
    
    func getPopularCategories() -> [HobbyCategory] {
        let categoryDistribution = Dictionary(grouping: allEvents, by: { $0.category })
            .mapValues { $0.count }
        
        return categoryDistribution
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { $0.key }
    }
    
    func getUpcomingEventsByDay() -> [Date: [Event]] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: upcomingEvents) { event in
            calendar.startOfDay(for: event.date)
        }
        
        return grouped
    }
    
    func getEventsForDate(_ date: Date) -> [Event] {
        let calendar = Calendar.current
        return allEvents.filter { event in
            calendar.isDate(event.date, inSameDayAs: date)
        }
    }
    
    func canRegisterForEvent(_ event: Event) -> Bool {
        return event.isUpcoming && !event.isFull && !event.isRegistered
    }
    
    func getRegistrationStatus(for event: Event) -> RegistrationStatus {
        if event.isPast {
            return .past
        } else if event.isRegistered {
            return .registered
        } else if event.isFull {
            return .full
        } else {
            return .available
        }
    }
    
    func formatEventDate(_ event: Event) -> String {
        let formatter = DateFormatter()
        
        if Calendar.current.isDateInToday(event.date) {
            formatter.timeStyle = .short
            return "Today at \(formatter.string(from: event.date))"
        } else if Calendar.current.isDateInTomorrow(event.date) {
            formatter.timeStyle = .short
            return "Tomorrow at \(formatter.string(from: event.date))"
        } else {
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            return formatter.string(from: event.date)
        }
    }
    
    func getDistanceToEvent(_ event: Event) -> String? {
        guard let userLocation = userLocation,
              let eventLat = event.location.latitude,
              let eventLon = event.location.longitude else { return nil }
        
        let eventLocation = CLLocation(latitude: eventLat, longitude: eventLon)
        let distance = userLocation.distance(from: eventLocation) / 1000 // Convert to km
        
        if distance < 1 {
            return String(format: "%.0fm away", distance * 1000)
        } else {
            return String(format: "%.1fkm away", distance)
        }
    }
}

enum EventFilter: String, CaseIterable {
    case upcoming = "Upcoming"
    case today = "Today"
    case thisWeek = "This Week"
    case free = "Free"
    case nearby = "Nearby"
    case bookmarked = "Bookmarked"
    case registered = "Registered"
    case past = "Past"
}

enum RegistrationStatus {
    case available
    case registered
    case full
    case past
}

struct EventStats {
    let totalEvents: Int
    let upcomingEvents: Int
    let freeEvents: Int
    let registeredEvents: Int
    let averageCost: Double
    let categoryDistribution: [HobbyCategory: Int]
    let difficultyDistribution: [DifficultyLevel: Int]
}
