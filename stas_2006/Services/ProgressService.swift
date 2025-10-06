//
//  ProgressService.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class ProgressService: ObservableObject {
    @Published var userProgress: [UUID: HobbyProgress] = [:]
    @Published var achievements: [Achievement] = []
    @Published var totalHoursSpent: Double = 0
    @Published var streakDays: Int = 0
    
    private let userDefaults = UserDefaults.standard
    private let progressKey = "UserProgress"
    private let achievementsKey = "UserAchievements"
    private let totalHoursKey = "TotalHours"
    private let streakKey = "StreakDays"
    private let lastActivityDateKey = "LastActivityDate"
    
    init() {
        loadProgress()
        checkAndUpdateStreak()
    }
    
    // MARK: - Progress Tracking
    func startHobby(_ hobbyId: UUID) {
        if userProgress[hobbyId] == nil {
            userProgress[hobbyId] = HobbyProgress()
            saveProgress()
            checkForAchievements()
        }
    }
    
    func logTime(for hobbyId: UUID, hours: Double, notes: String = "") {
        guard hours > 0 else { return }
        
        if userProgress[hobbyId] == nil {
            startHobby(hobbyId)
        }
        
        userProgress[hobbyId]?.hoursSpent += hours
        userProgress[hobbyId]?.lastActivityDate = Date()
        if !notes.isEmpty {
            userProgress[hobbyId]?.notes = notes
        }
        
        totalHoursSpent += hours
        updateStreak()
        updateSkillLevel(for: hobbyId)
        checkMilestones(for: hobbyId)
        checkForAchievements()
        saveProgress()
    }
    
    func updateSkillLevel(for hobbyId: UUID) {
        guard let progress = userProgress[hobbyId] else { return }
        
        let newLevel: SkillLevel
        switch progress.hoursSpent {
        case 0..<10:
            newLevel = .beginner
        case 10..<50:
            newLevel = .intermediate
        case 50..<150:
            newLevel = .advanced
        default:
            newLevel = .expert
        }
        
        if newLevel != progress.currentLevel {
            userProgress[hobbyId]?.currentLevel = newLevel
            
            // Award achievement for skill level up
            let achievement = Achievement(
                title: "Level Up!",
                description: "Reached \(newLevel.rawValue) level",
                iconName: "arrow.up.circle.fill",
                unlockedDate: Date(),
                category: "Progress"
            )
            achievements.append(achievement)
        }
    }
    
    func checkMilestones(for hobbyId: UUID) {
        guard let progress = userProgress[hobbyId] else { return }
        
        let milestoneHours: [Double] = [1, 5, 10, 25, 50, 100, 200]
        
        for hours in milestoneHours {
            if progress.hoursSpent >= hours {
                let milestoneExists = progress.milestones.contains { milestone in
                    milestone.targetHours == hours && milestone.isCompleted
                }
                
                if !milestoneExists {
                    let milestone = Milestone(
                        title: "\(Int(hours)) Hour\(hours == 1 ? "" : "s")",
                        description: "Spent \(Int(hours)) hour\(hours == 1 ? "" : "s") on this hobby",
                        targetHours: hours,
                        isCompleted: true,
                        completedDate: Date(),
                        reward: hours >= 50 ? "Special Badge" : nil
                    )
                    
                    userProgress[hobbyId]?.milestones.append(milestone)
                }
            }
        }
    }
    
    // MARK: - Streak Management
    private func updateStreak() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastActivityDate = userDefaults.object(forKey: lastActivityDateKey) as? Date ?? Date.distantPast
        let lastActivityDay = Calendar.current.startOfDay(for: lastActivityDate)
        
        if Calendar.current.isDate(today, equalTo: lastActivityDay, toGranularity: .day) {
            // Already logged today, no change to streak
            return
        } else if Calendar.current.date(byAdding: .day, value: 1, to: lastActivityDay) == today {
            // Consecutive day, increment streak
            streakDays += 1
        } else {
            // Streak broken, reset to 1
            streakDays = 1
        }
        
        userDefaults.set(Date(), forKey: lastActivityDateKey)
        userDefaults.set(streakDays, forKey: streakKey)
        
        checkStreakAchievements()
    }
    
    private func checkAndUpdateStreak() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastActivityDate = userDefaults.object(forKey: lastActivityDateKey) as? Date ?? Date.distantPast
        let lastActivityDay = Calendar.current.startOfDay(for: lastActivityDate)
        
        let daysBetween = Calendar.current.dateComponents([.day], from: lastActivityDay, to: today).day ?? 0
        
        if daysBetween > 1 {
            // Streak broken
            streakDays = 0
            userDefaults.set(0, forKey: streakKey)
        }
    }
    
    private func checkStreakAchievements() {
        let streakMilestones = [3, 7, 14, 30, 60, 100, 365]
        
        for milestone in streakMilestones {
            if streakDays == milestone {
                let achievement = Achievement(
                    title: "\(milestone) Day Streak!",
                    description: "Practiced hobbies for \(milestone) consecutive days",
                    iconName: "flame.fill",
                    unlockedDate: Date(),
                    category: "Consistency"
                )
                achievements.append(achievement)
                break
            }
        }
    }
    
    // MARK: - Achievement System
    private func checkForAchievements() {
        checkHoursAchievements()
        checkHobbyCountAchievements()
        checkDiversityAchievements()
    }
    
    private func checkHoursAchievements() {
        let hoursMilestones: [Double] = [10, 50, 100, 250, 500, 1000]
        
        for milestone in hoursMilestones {
            if totalHoursSpent >= milestone {
                let achievementExists = achievements.contains { achievement in
                    achievement.title.contains("\(Int(milestone)) Hours")
                }
                
                if !achievementExists {
                    let achievement = Achievement(
                        title: "\(Int(milestone)) Hours Total",
                        description: "Spent \(Int(milestone)) hours pursuing hobbies",
                        iconName: "clock.fill",
                        unlockedDate: Date(),
                        category: "Time"
                    )
                    achievements.append(achievement)
                }
            }
        }
    }
    
    private func checkHobbyCountAchievements() {
        let hobbyCount = userProgress.count
        let countMilestones = [1, 3, 5, 10, 15, 20]
        
        for milestone in countMilestones {
            if hobbyCount >= milestone {
                let achievementExists = achievements.contains { achievement in
                    achievement.title.contains("\(milestone) Hobbies")
                }
                
                if !achievementExists {
                    let achievement = Achievement(
                        title: "\(milestone) Hobbies Started",
                        description: "Started tracking \(milestone) different hobbies",
                        iconName: "star.fill",
                        unlockedDate: Date(),
                        category: "Exploration"
                    )
                    achievements.append(achievement)
                }
            }
        }
    }
    
    private func checkDiversityAchievements() {
        // Check if user has tried hobbies from different categories
        let categories = Set<HobbyCategory>(userProgress.keys.compactMap { hobbyId in
            // This would need to be connected to hobby service to get category
            // For now, we'll skip this check
            return nil
        })
        
        if categories.count >= 5 {
            let achievementExists = achievements.contains { achievement in
                achievement.title.contains("Well-Rounded")
            }
            
            if !achievementExists {
                let achievement = Achievement(
                    title: "Well-Rounded Explorer",
                    description: "Tried hobbies from 5 different categories",
                    iconName: "circle.grid.3x3.fill",
                    unlockedDate: Date(),
                    category: "Diversity"
                )
                achievements.append(achievement)
            }
        }
    }
    
    // MARK: - Data Access
    func getProgress(for hobbyId: UUID) -> HobbyProgress? {
        return userProgress[hobbyId]
    }
    
    func getAllProgress() -> [UUID: HobbyProgress] {
        return userProgress
    }
    
    func getRecentAchievements(limit: Int = 5) -> [Achievement] {
        return Array(achievements.sorted { $0.unlockedDate > $1.unlockedDate }.prefix(limit))
    }
    
    func getAchievements(for category: String) -> [Achievement] {
        return achievements.filter { $0.category == category }
    }
    
    // MARK: - Statistics
    func getWeeklyStats() -> [Double] {
        let calendar = Calendar.current
        _ = Date()
        var weeklyHours: [Double] = Array(repeating: 0, count: 7)
        
        for (_, progress) in userProgress {
            let dayOfWeek = calendar.component(.weekday, from: progress.lastActivityDate) - 1
            if dayOfWeek >= 0 && dayOfWeek < 7 {
                // This is simplified - in a real app, you'd track daily hours
                weeklyHours[dayOfWeek] += progress.hoursSpent / 30 // Rough estimate
            }
        }
        
        return weeklyHours
    }
    
    func getMonthlyProgress() -> Double {
        let calendar = Calendar.current
        let now = Date()
        let startOfMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
        
        let monthlyHours = userProgress.values.compactMap { progress in
            progress.lastActivityDate >= startOfMonth ? progress.hoursSpent : nil
        }.reduce(0, +)
        
        return monthlyHours
    }
    
    // MARK: - Data Persistence
    private func saveProgress() {
        if let encoded = try? JSONEncoder().encode(userProgress) {
            userDefaults.set(encoded, forKey: progressKey)
        }
        
        if let achievementsEncoded = try? JSONEncoder().encode(achievements) {
            userDefaults.set(achievementsEncoded, forKey: achievementsKey)
        }
        
        userDefaults.set(totalHoursSpent, forKey: totalHoursKey)
    }
    
    private func loadProgress() {
        if let data = userDefaults.data(forKey: progressKey),
           let decoded = try? JSONDecoder().decode([UUID: HobbyProgress].self, from: data) {
            self.userProgress = decoded
        }
        
        if let achievementsData = userDefaults.data(forKey: achievementsKey),
           let decodedAchievements = try? JSONDecoder().decode([Achievement].self, from: achievementsData) {
            self.achievements = decodedAchievements
        }
        
        self.totalHoursSpent = userDefaults.double(forKey: totalHoursKey)
        self.streakDays = userDefaults.integer(forKey: streakKey)
    }
    
    // MARK: - Reset Data
    func resetAllProgress() {
        userProgress.removeAll()
        achievements.removeAll()
        totalHoursSpent = 0
        streakDays = 0
        
        userDefaults.removeObject(forKey: progressKey)
        userDefaults.removeObject(forKey: achievementsKey)
        userDefaults.removeObject(forKey: totalHoursKey)
        userDefaults.removeObject(forKey: streakKey)
        userDefaults.removeObject(forKey: lastActivityDateKey)
    }
}
