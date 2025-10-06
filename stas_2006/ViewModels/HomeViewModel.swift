//
//  HomeViewModel.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class HomeViewModel: ObservableObject {
    @Published var featuredHobbies: [Hobby] = []
    @Published var suggestedHobbies: [Hobby] = []
    @Published var upcomingEvents: [Event] = []
    @Published var recentAchievements: [Achievement] = []
    @Published var weeklyProgress: [Double] = []
    @Published var currentStreak: Int = 0
    @Published var totalHoursThisMonth: Double = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let hobbyService: HobbyService
    private let eventService: EventService
    private let progressService: ProgressService
    private let userService: UserService
    private var cancellables = Set<AnyCancellable>()
    
    init(hobbyService: HobbyService, eventService: EventService, progressService: ProgressService, userService: UserService) {
        self.hobbyService = hobbyService
        self.eventService = eventService
        self.progressService = progressService
        self.userService = userService
        
        setupBindings()
        loadHomeData()
    }
    
    private func setupBindings() {
        // Listen to user changes to update suggestions
        userService.$currentUser
            .sink { [weak self] user in
                if user != nil {
                    self?.updateSuggestions()
                }
            }
            .store(in: &cancellables)
        
        // Listen to progress changes
        progressService.$streakDays
            .assign(to: \.currentStreak, on: self)
            .store(in: &cancellables)
        
        progressService.$achievements
            .map { Array($0.prefix(3)) }
            .assign(to: \.recentAchievements, on: self)
            .store(in: &cancellables)
    }
    
    func loadHomeData() {
        isLoading = true
        errorMessage = nil
        
        // Load featured hobbies
        featuredHobbies = hobbyService.featuredHobbies
        
        // Load upcoming events
        upcomingEvents = eventService.getUpcomingEvents(limit: 3)
        
        // Load progress data
        weeklyProgress = progressService.getWeeklyStats()
        totalHoursThisMonth = progressService.getMonthlyProgress()
        
        // Update suggestions based on current user
        updateSuggestions()
        
        isLoading = false
    }
    
    private func updateSuggestions() {
        guard let user = userService.currentUser else {
            suggestedHobbies = Array(hobbyService.hobbies.shuffled().prefix(4))
            return
        }
        
        suggestedHobbies = hobbyService.suggestHobbies(for: user, count: 4)
    }
    
    func refreshData() {
        loadHomeData()
    }
    
    func toggleHobbyBookmark(_ hobbyId: UUID) {
        hobbyService.toggleBookmark(for: hobbyId)
        // Update local arrays
        if let index = featuredHobbies.firstIndex(where: { $0.id == hobbyId }) {
            featuredHobbies[index].isBookmarked.toggle()
        }
        if let index = suggestedHobbies.firstIndex(where: { $0.id == hobbyId }) {
            suggestedHobbies[index].isBookmarked.toggle()
        }
    }
    
    func toggleEventBookmark(_ eventId: UUID) {
        eventService.toggleBookmark(for: eventId)
        // Update local array
        if let index = upcomingEvents.firstIndex(where: { $0.id == eventId }) {
            upcomingEvents[index].isBookmarked.toggle()
        }
    }
    
    func getGreeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = userService.currentUser?.name ?? "there"
        
        switch hour {
        case 5..<12:
            return "Good morning, \(name)!"
        case 12..<17:
            return "Good afternoon, \(name)!"
        case 17..<22:
            return "Good evening, \(name)!"
        default:
            return "Hello, \(name)!"
        }
    }
    
    func getMotivationalMessage() -> String {
        let messages = [
            "Ready to explore something new today?",
            "Your next favorite hobby is waiting to be discovered!",
            "Small steps lead to big achievements.",
            "Every expert was once a beginner.",
            "Today is perfect for trying something creative!",
            "What will you learn today?",
            "Your hobby journey continues...",
            "Discover the joy in learning something new!"
        ]
        
        return messages.randomElement() ?? messages[0]
    }
    
    func getProgressSummary() -> String {
        guard let user = userService.currentUser else {
            return "Start your hobby journey today!"
        }
        
        let hobbiesCount = user.skillLevels.count
        let totalHours = Int(user.totalHoursSpent)
        
        if hobbiesCount == 0 {
            return "Ready to start your first hobby?"
        } else if hobbiesCount == 1 {
            return "You've spent \(totalHours) hours on your hobby!"
        } else {
            return "You're exploring \(hobbiesCount) hobbies with \(totalHours) total hours!"
        }
    }
    
    func getStreakMessage() -> String {
        switch currentStreak {
        case 0:
            return "Start a new streak today!"
        case 1:
            return "Great start! Keep it going!"
        case 2...6:
            return "\(currentStreak) days strong! 🔥"
        case 7...13:
            return "Amazing \(currentStreak)-day streak! 🌟"
        case 14...29:
            return "Incredible \(currentStreak)-day streak! 🚀"
        default:
            return "Legendary \(currentStreak)-day streak! 👑"
        }
    }
    
    func hasAnyProgress() -> Bool {
        return progressService.totalHoursSpent > 0 || !progressService.achievements.isEmpty
    }
    
    func getQuickActions() -> [QuickAction] {
        return [
            QuickAction(
                title: "Log Time",
                icon: "clock.fill",
                color: "#fcc418",
                action: .logTime
            ),
            QuickAction(
                title: "Discover",
                icon: "magnifyingglass",
                color: "#3cc45b",
                action: .discover
            ),
            QuickAction(
                title: "Events",
                icon: "calendar",
                color: "#3e4464",
                action: .events
            ),
            QuickAction(
                title: "Community",
                icon: "person.3.fill",
                color: "#fcc418",
                action: .community
            )
        ]
    }
}

struct QuickAction: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let color: String
    let action: QuickActionType
}

enum QuickActionType {
    case logTime
    case discover
    case events
    case community
}
