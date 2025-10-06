//
//  UserService.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class UserService: ObservableObject {
    @Published var currentUser: User?
    @Published var isOnboardingCompleted: Bool = false
    
    private let userDefaults = UserDefaults.standard
    private let currentUserKey = "CurrentUser"
    private let onboardingKey = "OnboardingCompleted"
    
    init() {
        loadUser()
        loadOnboardingStatus()
    }
    
    // MARK: - User Management
    func createUser(name: String, email: String) -> User {
        let user = User(name: name, email: email)
        currentUser = user
        saveUser()
        return user
    }
    
    func updateUser(_ user: User) {
        currentUser = user
        saveUser()
    }
    
    func updateUserPreferences(_ preferences: UserPreferences) {
        currentUser?.preferences = preferences
        saveUser()
    }
    
    func addFavoriteHobby(_ hobbyName: String) {
        guard var user = currentUser else { return }
        if !user.favoriteHobbies.contains(hobbyName) {
            user.favoriteHobbies.append(hobbyName)
            currentUser = user
            saveUser()
        }
    }
    
    func removeFavoriteHobby(_ hobbyName: String) {
        guard var user = currentUser else { return }
        user.favoriteHobbies.removeAll { $0 == hobbyName }
        currentUser = user
        saveUser()
    }
    
    func updateSkillLevel(for category: String, level: SkillLevel) {
        guard var user = currentUser else { return }
        user.skillLevels[category] = level
        currentUser = user
        saveUser()
    }
    
    func addAchievement(_ achievement: Achievement) {
        guard var user = currentUser else { return }
        user.achievements.append(achievement)
        currentUser = user
        saveUser()
    }
    
    func updateTotalHours(_ hours: Double) {
        guard var user = currentUser else { return }
        user.totalHoursSpent = hours
        currentUser = user
        saveUser()
    }
    
    // MARK: - Onboarding
    func completeOnboarding() {
        isOnboardingCompleted = true
        userDefaults.set(true, forKey: onboardingKey)
    }
    
    func resetOnboarding() {
        isOnboardingCompleted = false
        userDefaults.set(false, forKey: onboardingKey)
    }
    
    // MARK: - User Preferences
    func toggleNotifications() {
        guard var user = currentUser else { return }
        user.preferences.notificationsEnabled.toggle()
        currentUser = user
        saveUser()
    }
    
    func updateReminderTime(_ time: Date) {
        guard var user = currentUser else { return }
        user.preferences.reminderTime = time
        currentUser = user
        saveUser()
    }
    
    func updatePreferredDifficulty(_ difficulty: DifficultyLevel) {
        guard var user = currentUser else { return }
        user.preferences.preferredDifficulty = difficulty
        currentUser = user
        saveUser()
    }
    
    func updateInterests(_ interests: [HobbyCategory]) {
        guard var user = currentUser else { return }
        user.preferences.interests = interests
        currentUser = user
        saveUser()
    }
    
    func toggleDarkMode() {
        guard var user = currentUser else { return }
        user.preferences.darkModeEnabled.toggle()
        currentUser = user
        saveUser()
    }
    
    func toggleLocationServices() {
        guard var user = currentUser else { return }
        user.preferences.locationServicesEnabled.toggle()
        currentUser = user
        saveUser()
    }
    
    // MARK: - Account Management
    func deleteAccount() {
        currentUser = nil
        isOnboardingCompleted = false
        
        // Clear all user data
        userDefaults.removeObject(forKey: currentUserKey)
        userDefaults.removeObject(forKey: onboardingKey)
        
        // Clear other app data
        let keys = [
            "SavedHobbies", "UserProgress", "UserAchievements", "TotalHours", "StreakDays",
            "LastActivityDate", "CommunityPosts", "BookmarkedPosts", "UserPosts",
            "SavedEvents", "BookmarkedEvents", "RegisteredEvents"
        ]
        
        for key in keys {
            userDefaults.removeObject(forKey: key)
        }
    }
    
    func exportUserData() -> [String: Any] {
        guard let user = currentUser else { return [:] }
        
        var data: [String: Any] = [:]
        
        // User information
        data["user"] = [
            "name": user.name,
            "email": user.email,
            "joinedDate": user.joinedDate,
            "favoriteHobbies": user.favoriteHobbies,
            "skillLevels": user.skillLevels.mapValues { $0.rawValue },
            "totalHoursSpent": user.totalHoursSpent,
            "achievements": user.achievements.map { [
                "title": $0.title,
                "description": $0.description,
                "unlockedDate": $0.unlockedDate,
                "category": $0.category
            ]},
            "preferences": [
                "notificationsEnabled": user.preferences.notificationsEnabled,
                "reminderTime": user.preferences.reminderTime,
                "preferredDifficulty": user.preferences.preferredDifficulty.rawValue,
                "interests": user.preferences.interests.map { $0.rawValue },
                "darkModeEnabled": user.preferences.darkModeEnabled,
                "locationServicesEnabled": user.preferences.locationServicesEnabled
            ]
        ]
        
        // App data
        data["exportDate"] = Date()
        data["appVersion"] = "1.0"
        
        return data
    }
    
    // MARK: - User Statistics
    func getUserStats() -> [String: Any] {
        guard let user = currentUser else { return [:] }
        
        let daysSinceJoined = Calendar.current.dateComponents([.day], from: user.joinedDate, to: Date()).day ?? 0
        let averageHoursPerDay = daysSinceJoined > 0 ? user.totalHoursSpent / Double(daysSinceJoined) : 0
        
        return [
            "totalHoursSpent": user.totalHoursSpent,
            "daysSinceJoined": daysSinceJoined,
            "averageHoursPerDay": averageHoursPerDay,
            "totalAchievements": user.achievements.count,
            "favoriteHobbiesCount": user.favoriteHobbies.count,
            "skillLevelsCount": user.skillLevels.count,
            "joinedDate": user.joinedDate
        ]
    }
    
    func getSkillLevelDistribution() -> [SkillLevel: Int] {
        guard let user = currentUser else { return [:] }
        
        var distribution: [SkillLevel: Int] = [:]
        for level in SkillLevel.allCases {
            distribution[level] = 0
        }
        
        for (_, level) in user.skillLevels {
            distribution[level, default: 0] += 1
        }
        
        return distribution
    }
    
    func getAchievementsByCategory() -> [String: Int] {
        guard let user = currentUser else { return [:] }
        
        var categoryCount: [String: Int] = [:]
        for achievement in user.achievements {
            categoryCount[achievement.category, default: 0] += 1
        }
        
        return categoryCount
    }
    
    // MARK: - Data Persistence
    private func saveUser() {
        guard let user = currentUser else { return }
        
        if let encoded = try? JSONEncoder().encode(user) {
            userDefaults.set(encoded, forKey: currentUserKey)
        }
    }
    
    private func loadUser() {
        if let data = userDefaults.data(forKey: currentUserKey),
           let decoded = try? JSONDecoder().decode(User.self, from: data) {
            self.currentUser = decoded
        }
    }
    
    private func loadOnboardingStatus() {
        isOnboardingCompleted = userDefaults.bool(forKey: onboardingKey)
    }
    
    // MARK: - Sample User
    func createSampleUser() {
        let sampleUser = User(name: "Alex Johnson", email: "alex@example.com")
        var user = sampleUser
        
        // Add some sample data
        user.favoriteHobbies = ["Photography", "Gardening", "Cooking"]
        user.skillLevels = [
            "Photography": .intermediate,
            "Gardening": .beginner,
            "Cooking": .advanced
        ]
        user.totalHoursSpent = 45.5
        user.preferences.interests = [.photography, .gardening, .cooking, .arts]
        user.preferences.preferredDifficulty = .intermediate
        
        // Add some achievements
        user.achievements = [
            Achievement(
                title: "First Steps",
                description: "Started your first hobby",
                iconName: "star.fill",
                unlockedDate: Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date(),
                category: "Getting Started"
            ),
            Achievement(
                title: "10 Hours",
                description: "Spent 10 hours pursuing hobbies",
                iconName: "clock.fill",
                unlockedDate: Calendar.current.date(byAdding: .day, value: -15, to: Date()) ?? Date(),
                category: "Time"
            ),
            Achievement(
                title: "3 Day Streak",
                description: "Practiced hobbies for 3 consecutive days",
                iconName: "flame.fill",
                unlockedDate: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date(),
                category: "Consistency"
            )
        ]
        
        currentUser = user
        saveUser()
    }
}
