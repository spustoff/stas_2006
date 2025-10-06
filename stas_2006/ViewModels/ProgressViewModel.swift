//
//  ProgressViewModel.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class ProgressViewModel: ObservableObject {
    @Published var userProgress: [UUID: HobbyProgress] = [:]
    @Published var achievements: [Achievement] = []
    @Published var totalHoursSpent: Double = 0
    @Published var streakDays: Int = 0
    @Published var weeklyStats: [Double] = []
    @Published var monthlyProgress: Double = 0
    @Published var selectedTimeFrame: TimeFrame = .week
    @Published var showingLogTimeSheet: Bool = false
    @Published var selectedHobbyForLogging: Hobby?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let progressService: ProgressService
    private let hobbyService: HobbyService
    private let userService: UserService
    private var cancellables = Set<AnyCancellable>()
    
    init(progressService: ProgressService, hobbyService: HobbyService, userService: UserService) {
        self.progressService = progressService
        self.hobbyService = hobbyService
        self.userService = userService
        
        setupBindings()
        loadProgressData()
    }
    
    private func setupBindings() {
        progressService.$userProgress
            .assign(to: \.userProgress, on: self)
            .store(in: &cancellables)
        
        progressService.$achievements
            .assign(to: \.achievements, on: self)
            .store(in: &cancellables)
        
        progressService.$totalHoursSpent
            .assign(to: \.totalHoursSpent, on: self)
            .store(in: &cancellables)
        
        progressService.$streakDays
            .assign(to: \.streakDays, on: self)
            .store(in: &cancellables)
    }
    
    private func loadProgressData() {
        isLoading = true
        errorMessage = nil
        
        weeklyStats = progressService.getWeeklyStats()
        monthlyProgress = progressService.getMonthlyProgress()
        
        isLoading = false
    }
    
    func logTime(for hobbyId: UUID, hours: Double, notes: String = "") {
        progressService.logTime(for: hobbyId, hours: hours, notes: notes)
        
        // Update user service with new total hours
        userService.updateTotalHours(progressService.totalHoursSpent)
        
        // Refresh stats
        weeklyStats = progressService.getWeeklyStats()
        monthlyProgress = progressService.getMonthlyProgress()
    }
    
    func startHobby(_ hobbyId: UUID) {
        progressService.startHobby(hobbyId)
    }
    
    func getProgress(for hobbyId: UUID) -> HobbyProgress? {
        return progressService.getProgress(for: hobbyId)
    }
    
    func getHobbiesWithProgress() -> [(Hobby, HobbyProgress)] {
        var hobbiesWithProgress: [(Hobby, HobbyProgress)] = []
        
        for (hobbyId, progress) in userProgress {
            if let hobby = hobbyService.hobbies.first(where: { $0.id == hobbyId }) {
                hobbiesWithProgress.append((hobby, progress))
            }
        }
        
        return hobbiesWithProgress.sorted { $0.1.hoursSpent > $1.1.hoursSpent }
    }
    
    func getTopHobbiesByTime(limit: Int = 5) -> [(Hobby, HobbyProgress)] {
        return Array(getHobbiesWithProgress().prefix(limit))
    }
    
    func getRecentAchievements(limit: Int = 5) -> [Achievement] {
        return progressService.getRecentAchievements(limit: limit)
    }
    
    func getAchievements(for category: String) -> [Achievement] {
        return progressService.getAchievements(for: category)
    }
    
    func getAchievementCategories() -> [String] {
        let categories = Set(achievements.map { $0.category })
        return Array(categories).sorted()
    }
    
    func getTotalAchievements() -> Int {
        return achievements.count
    }
    
    func getAverageHoursPerDay() -> Double {
        guard let user = userService.currentUser else { return 0 }
        
        let daysSinceJoined = Calendar.current.dateComponents([.day], from: user.joinedDate, to: Date()).day ?? 1
        return totalHoursSpent / Double(max(daysSinceJoined, 1))
    }
    
    func getSkillLevelDistribution() -> [SkillLevel: Int] {
        var distribution: [SkillLevel: Int] = [:]
        for level in SkillLevel.allCases {
            distribution[level] = 0
        }
        
        for (_, progress) in userProgress {
            distribution[progress.currentLevel, default: 0] += 1
        }
        
        return distribution
    }
    
    func getMostActiveDay() -> String {
        let weeklyStats = progressService.getWeeklyStats()
        guard let maxIndex = weeklyStats.enumerated().max(by: { $0.element < $1.element })?.offset else {
            return "No data"
        }
        
        let dayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        return dayNames[maxIndex]
    }
    
    func getProgressSummary() -> ProgressSummary {
        let hobbiesCount = userProgress.count
        let completedMilestones = userProgress.values.flatMap { $0.milestones.filter { $0.isCompleted } }.count
        let averageSkillLevel = getAverageSkillLevel()
        
        return ProgressSummary(
            totalHours: totalHoursSpent,
            hobbiesTracked: hobbiesCount,
            currentStreak: streakDays,
            totalAchievements: achievements.count,
            completedMilestones: completedMilestones,
            averageSkillLevel: averageSkillLevel,
            averageHoursPerDay: getAverageHoursPerDay()
        )
    }
    
    private func getAverageSkillLevel() -> SkillLevel {
        guard !userProgress.isEmpty else { return .beginner }
        
        let skillValues = userProgress.values.map { progress -> Double in
            switch progress.currentLevel {
            case .beginner: return 1.0
            case .intermediate: return 2.0
            case .advanced: return 3.0
            case .expert: return 4.0
            }
        }
        
        let average = skillValues.reduce(0, +) / Double(skillValues.count)
        
        switch average {
        case 0..<1.5: return .beginner
        case 1.5..<2.5: return .intermediate
        case 2.5..<3.5: return .advanced
        default: return .expert
        }
    }
    
    func getTimeFrameData() -> [Double] {
        switch selectedTimeFrame {
        case .week:
            return weeklyStats
        case .month:
            return getMonthlyStats()
        case .year:
            return getYearlyStats()
        }
    }
    
    private func getMonthlyStats() -> [Double] {
        // Simplified monthly stats - in a real app, you'd track daily data
        let daysInMonth = Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
        let averagePerDay = monthlyProgress / Double(daysInMonth)
        return Array(repeating: averagePerDay, count: daysInMonth)
    }
    
    private func getYearlyStats() -> [Double] {
        // Simplified yearly stats - in a real app, you'd track monthly data
        let monthlyAverage = totalHoursSpent / 12
        return Array(repeating: monthlyAverage, count: 12)
    }
    
    func getTimeFrameLabels() -> [String] {
        switch selectedTimeFrame {
        case .week:
            return ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        case .month:
            let daysInMonth = Calendar.current.range(of: .day, in: .month, for: Date())?.count ?? 30
            return (1...daysInMonth).map { String($0) }
        case .year:
            return ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        }
    }
    
    func refreshData() {
        loadProgressData()
    }
    
    func showLogTimeSheet(for hobby: Hobby? = nil) {
        selectedHobbyForLogging = hobby
        showingLogTimeSheet = true
    }
    
    func hideLogTimeSheet() {
        showingLogTimeSheet = false
        selectedHobbyForLogging = nil
    }
    
    func getMotivationalMessage() -> String {
        let messages = [
            "Every hour counts towards mastery!",
            "Consistency is the key to progress.",
            "You're building amazing skills!",
            "Keep up the great work!",
            "Your dedication is inspiring!",
            "Progress, not perfection!",
            "You're on the right path!",
            "Small steps, big achievements!"
        ]
        
        return messages.randomElement() ?? messages[0]
    }
    
    func getNextMilestone(for hobbyId: UUID) -> Milestone? {
        guard let progress = userProgress[hobbyId] else { return nil }
        
        let nextHours: [Double] = [1, 5, 10, 25, 50, 100, 200, 500]
        
        for hours in nextHours {
            if progress.hoursSpent < hours {
                return Milestone(
                    title: "\(Int(hours)) Hour\(hours == 1 ? "" : "s")",
                    description: "Reach \(Int(hours)) hour\(hours == 1 ? "" : "s") in this hobby",
                    targetHours: hours,
                    isCompleted: false,
                    completedDate: nil,
                    reward: hours >= 50 ? "Special Badge" : nil
                )
            }
        }
        
        return nil
    }
}

enum TimeFrame: String, CaseIterable {
    case week = "Week"
    case month = "Month"
    case year = "Year"
}

struct ProgressSummary {
    let totalHours: Double
    let hobbiesTracked: Int
    let currentStreak: Int
    let totalAchievements: Int
    let completedMilestones: Int
    let averageSkillLevel: SkillLevel
    let averageHoursPerDay: Double
}
