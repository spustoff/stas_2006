//
//  Hobby.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation

struct Hobby: Identifiable, Codable, Hashable {
    let id = UUID()
    let name: String
    let description: String
    let category: HobbyCategory
    let difficulty: DifficultyLevel
    let estimatedTimeToLearn: TimeInterval // in hours
    let requiredMaterials: [String]
    let benefits: [String]
    let iconName: String
    let imageNames: [String]
    let tags: [String]
    let popularity: Double // 0.0 to 1.0
    let costLevel: CostLevel
    let isIndoor: Bool
    let isOutdoor: Bool
    let minAge: Int
    let maxGroupSize: Int?
    
    // User-specific data
    var isBookmarked: Bool = false
    var userProgress: HobbyProgress?
    
    static func == (lhs: Hobby, rhs: Hobby) -> Bool {
        lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum HobbyCategory: String, CaseIterable, Codable {
    case arts = "Arts & Crafts"
    case sports = "Sports & Fitness"
    case music = "Music"
    case cooking = "Cooking & Baking"
    case technology = "Technology"
    case reading = "Reading & Writing"
    case gardening = "Gardening"
    case photography = "Photography"
    case gaming = "Gaming"
    case outdoor = "Outdoor Activities"
    case collecting = "Collecting"
    case diy = "DIY & Building"
    case wellness = "Wellness & Mindfulness"
    case social = "Social Activities"
    
    var iconName: String {
        switch self {
        case .arts: return "paintbrush.fill"
        case .sports: return "figure.run"
        case .music: return "music.note"
        case .cooking: return "fork.knife"
        case .technology: return "laptopcomputer"
        case .reading: return "book.fill"
        case .gardening: return "leaf.fill"
        case .photography: return "camera.fill"
        case .gaming: return "gamecontroller.fill"
        case .outdoor: return "mountain.2.fill"
        case .collecting: return "tray.full.fill"
        case .diy: return "hammer.fill"
        case .wellness: return "heart.fill"
        case .social: return "person.3.fill"
        }
    }
    
    var color: String {
        switch self {
        case .arts: return "#ff6b6b"
        case .sports: return "#4ecdc4"
        case .music: return "#45b7d1"
        case .cooking: return "#f9ca24"
        case .technology: return "#6c5ce7"
        case .reading: return "#a29bfe"
        case .gardening: return "#00b894"
        case .photography: return "#e17055"
        case .gaming: return "#fd79a8"
        case .outdoor: return "#00cec9"
        case .collecting: return "#fdcb6e"
        case .diy: return "#e84393"
        case .wellness: return "#55a3ff"
        case .social: return "#fd79a8"
        }
    }
}

enum CostLevel: String, CaseIterable, Codable {
    case free = "Free"
    case low = "Low Cost"
    case medium = "Medium Cost"
    case high = "High Cost"
    
    var iconName: String {
        switch self {
        case .free: return "gift.fill"
        case .low: return "dollarsign.circle.fill"
        case .medium: return "banknote.fill"
        case .high: return "creditcard.fill"
        }
    }
}

struct HobbyProgress: Codable {
    var currentLevel: SkillLevel
    var hoursSpent: Double
    var startDate: Date
    var lastActivityDate: Date
    var milestones: [Milestone]
    var notes: String
    
    init() {
        self.currentLevel = .beginner
        self.hoursSpent = 0.0
        self.startDate = Date()
        self.lastActivityDate = Date()
        self.milestones = []
        self.notes = ""
    }
}

struct Milestone: Identifiable, Codable {
    let id = UUID()
    let title: String
    let description: String
    let targetHours: Double
    let isCompleted: Bool
    let completedDate: Date?
    let reward: String?
}
