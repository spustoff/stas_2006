//
//  User.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation

struct User: Identifiable, Codable {
    let id = UUID()
    var name: String
    var email: String
    var profileImageName: String
    var joinedDate: Date
    var favoriteHobbies: [String]
    var skillLevels: [String: SkillLevel]
    var totalHoursSpent: Double
    var achievements: [Achievement]
    var preferences: UserPreferences
    
    init(name: String, email: String, profileImageName: String = "person.circle.fill") {
        self.name = name
        self.email = email
        self.profileImageName = profileImageName
        self.joinedDate = Date()
        self.favoriteHobbies = []
        self.skillLevels = [:]
        self.totalHoursSpent = 0.0
        self.achievements = []
        self.preferences = UserPreferences()
    }
}

struct UserPreferences: Codable {
    var notificationsEnabled: Bool = true
    var reminderTime: Date = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date()
    var preferredDifficulty: DifficultyLevel = .beginner
    var interests: [HobbyCategory] = []
    var darkModeEnabled: Bool = false
    var locationServicesEnabled: Bool = false
}

enum SkillLevel: String, CaseIterable, Codable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"
    case expert = "Expert"
    
    var color: String {
        switch self {
        case .beginner: return "#fcc418"
        case .intermediate: return "#3cc45b"
        case .advanced: return "#3e4464"
        case .expert: return "#8b5cf6"
        }
    }
    
    var progress: Double {
        switch self {
        case .beginner: return 0.25
        case .intermediate: return 0.5
        case .advanced: return 0.75
        case .expert: return 1.0
        }
    }
}

enum DifficultyLevel: String, CaseIterable, Codable {
    case beginner = "Beginner"
    case intermediate = "Intermediate"
    case advanced = "Advanced"
}

struct Achievement: Identifiable, Codable {
    let id = UUID()
    let title: String
    let description: String
    let iconName: String
    let unlockedDate: Date
    let category: String
}
