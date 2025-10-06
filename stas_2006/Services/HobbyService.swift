//
//  HobbyService.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class HobbyService: ObservableObject {
    @Published var hobbies: [Hobby] = []
    @Published var featuredHobbies: [Hobby] = []
    @Published var trendingHobbies: [Hobby] = []
    
    private let userDefaults = UserDefaults.standard
    private let hobbiesKey = "SavedHobbies"
    
    init() {
        loadSampleHobbies()
        loadHobbies()
    }
    
    // MARK: - Hobby Discovery Algorithm
    func suggestHobbies(for user: User, count: Int = 10) -> [Hobby] {
        var suggestions: [Hobby] = []
        let userInterests = Set(user.preferences.interests)
        let userSkillLevels = user.skillLevels
        
        // Score hobbies based on user preferences
        let scoredHobbies = hobbies.map { hobby -> (hobby: Hobby, score: Double) in
            var score: Double = 0
            
            // Interest match (highest weight)
            if userInterests.contains(hobby.category) {
                score += 50
            }
            
            // Difficulty preference match
            if hobby.difficulty == user.preferences.preferredDifficulty {
                score += 30
            }
            
            // Skill level consideration
            if let userLevel = userSkillLevels[hobby.category.rawValue] {
                switch (userLevel, hobby.difficulty) {
                case (.beginner, .beginner), (.intermediate, .intermediate), (.advanced, .advanced):
                    score += 20
                case (.intermediate, .beginner), (.advanced, .intermediate):
                    score += 10 // Slightly easier is okay
                default:
                    score -= 10 // Too difficult or too easy
                }
            }
            
            // Popularity boost
            score += hobby.popularity * 15
            
            // Cost consideration (prefer lower cost for beginners)
            switch hobby.costLevel {
            case .free:
                score += 10
            case .low:
                score += 5
            case .medium:
                score -= 2
            case .high:
                score -= 5
            }
            
            // Random factor for variety
            score += Double.random(in: 0...5)
            
            return (hobby, score)
        }
        
        // Sort by score and return top suggestions
        suggestions = scoredHobbies
            .sorted { $0.score > $1.score }
            .prefix(count)
            .map { $0.hobby }
        
        return suggestions
    }
    
    // MARK: - Hobby Management
    func addHobby(_ hobby: Hobby) {
        hobbies.append(hobby)
        saveHobbies()
    }
    
    func updateHobby(_ hobby: Hobby) {
        if let index = hobbies.firstIndex(where: { $0.id == hobby.id }) {
            hobbies[index] = hobby
            saveHobbies()
        }
    }
    
    func deleteHobby(_ hobby: Hobby) {
        hobbies.removeAll { $0.id == hobby.id }
        saveHobbies()
    }
    
    func toggleBookmark(for hobbyId: UUID) {
        if let index = hobbies.firstIndex(where: { $0.id == hobbyId }) {
            hobbies[index].isBookmarked.toggle()
            saveHobbies()
        }
    }
    
    // MARK: - Search and Filter
    func searchHobbies(query: String) -> [Hobby] {
        guard !query.isEmpty else { return hobbies }
        
        return hobbies.filter { hobby in
            hobby.name.localizedCaseInsensitiveContains(query) ||
            hobby.description.localizedCaseInsensitiveContains(query) ||
            hobby.tags.contains { $0.localizedCaseInsensitiveContains(query) } ||
            hobby.category.rawValue.localizedCaseInsensitiveContains(query)
        }
    }
    
    func filterHobbies(by category: HobbyCategory? = nil, 
                      difficulty: DifficultyLevel? = nil,
                      costLevel: CostLevel? = nil,
                      isIndoor: Bool? = nil) -> [Hobby] {
        return hobbies.filter { hobby in
            if let category = category, hobby.category != category { return false }
            if let difficulty = difficulty, hobby.difficulty != difficulty { return false }
            if let costLevel = costLevel, hobby.costLevel != costLevel { return false }
            if let isIndoor = isIndoor, hobby.isIndoor != isIndoor { return false }
            return true
        }
    }
    
    func getHobbiesByCategory(_ category: HobbyCategory) -> [Hobby] {
        return hobbies.filter { $0.category == category }
    }
    
    func getBookmarkedHobbies() -> [Hobby] {
        return hobbies.filter { $0.isBookmarked }
    }
    
    func getTrendingHobbies() -> [Hobby] {
        return hobbies
            .sorted { $0.popularity > $1.popularity }
            .prefix(10)
            .map { $0 }
    }
    
    // MARK: - Data Persistence
    private func saveHobbies() {
        if let encoded = try? JSONEncoder().encode(hobbies) {
            userDefaults.set(encoded, forKey: hobbiesKey)
        }
    }
    
    private func loadHobbies() {
        if let data = userDefaults.data(forKey: hobbiesKey),
           let decoded = try? JSONDecoder().decode([Hobby].self, from: data) {
            self.hobbies = decoded
        }
    }
    
    // MARK: - Sample Data
    private func loadSampleHobbies() {
        hobbies = [
            Hobby(
                name: "Digital Photography",
                description: "Capture beautiful moments and learn the art of composition, lighting, and post-processing.",
                category: .photography,
                difficulty: .beginner,
                estimatedTimeToLearn: 40,
                requiredMaterials: ["Digital camera or smartphone", "Photo editing software"],
                benefits: ["Creative expression", "Preserves memories", "Can become profitable"],
                iconName: "camera.fill",
                imageNames: ["photography1", "photography2"],
                tags: ["creative", "artistic", "technical", "outdoor"],
                popularity: 0.85,
                costLevel: .medium,
                isIndoor: true,
                isOutdoor: true,
                minAge: 8,
                maxGroupSize: nil
            ),
            Hobby(
                name: "Urban Gardening",
                description: "Grow your own herbs, vegetables, and flowers in small spaces using containers and vertical gardens.",
                category: .gardening,
                difficulty: .beginner,
                estimatedTimeToLearn: 20,
                requiredMaterials: ["Containers", "Potting soil", "Seeds or seedlings", "Basic tools"],
                benefits: ["Fresh produce", "Stress relief", "Environmental impact", "Cost savings"],
                iconName: "leaf.fill",
                imageNames: ["gardening1", "gardening2"],
                tags: ["sustainable", "healthy", "relaxing", "productive"],
                popularity: 0.78,
                costLevel: .low,
                isIndoor: true,
                isOutdoor: true,
                minAge: 5,
                maxGroupSize: 4
            ),
            Hobby(
                name: "Watercolor Painting",
                description: "Express creativity through the fluid and translucent medium of watercolors.",
                category: .arts,
                difficulty: .intermediate,
                estimatedTimeToLearn: 60,
                requiredMaterials: ["Watercolor paints", "Watercolor paper", "Brushes", "Water containers"],
                benefits: ["Artistic expression", "Mindfulness", "Fine motor skills", "Color theory"],
                iconName: "paintbrush.fill",
                imageNames: ["watercolor1", "watercolor2"],
                tags: ["artistic", "meditative", "colorful", "expressive"],
                popularity: 0.72,
                costLevel: .medium,
                isIndoor: true,
                isOutdoor: false,
                minAge: 10,
                maxGroupSize: 8
            ),
            Hobby(
                name: "Rock Climbing",
                description: "Challenge yourself physically and mentally while exploring vertical landscapes.",
                category: .sports,
                difficulty: .intermediate,
                estimatedTimeToLearn: 80,
                requiredMaterials: ["Climbing shoes", "Harness", "Helmet", "Chalk bag"],
                benefits: ["Full body workout", "Problem solving", "Confidence building", "Community"],
                iconName: "mountain.2.fill",
                imageNames: ["climbing1", "climbing2"],
                tags: ["adventure", "fitness", "challenging", "outdoor"],
                popularity: 0.68,
                costLevel: .high,
                isIndoor: true,
                isOutdoor: true,
                minAge: 12,
                maxGroupSize: 6
            ),
            Hobby(
                name: "Sourdough Baking",
                description: "Master the ancient art of bread making using wild yeast and natural fermentation.",
                category: .cooking,
                difficulty: .intermediate,
                estimatedTimeToLearn: 50,
                requiredMaterials: ["Flour", "Water", "Salt", "Kitchen scale", "Mixing bowls"],
                benefits: ["Delicious bread", "Understanding fermentation", "Patience", "Sharing with others"],
                iconName: "fork.knife",
                imageNames: ["baking1", "baking2"],
                tags: ["culinary", "traditional", "patient", "rewarding"],
                popularity: 0.75,
                costLevel: .low,
                isIndoor: true,
                isOutdoor: false,
                minAge: 14,
                maxGroupSize: 4
            ),
            Hobby(
                name: "Arduino Programming",
                description: "Learn electronics and programming by building interactive projects and gadgets.",
                category: .technology,
                difficulty: .intermediate,
                estimatedTimeToLearn: 70,
                requiredMaterials: ["Arduino board", "Breadboard", "Electronic components", "Computer"],
                benefits: ["Technical skills", "Problem solving", "Innovation", "STEM learning"],
                iconName: "laptopcomputer",
                imageNames: ["arduino1", "arduino2"],
                tags: ["technical", "innovative", "educational", "maker"],
                popularity: 0.65,
                costLevel: .medium,
                isIndoor: true,
                isOutdoor: false,
                minAge: 12,
                maxGroupSize: 3
            ),
            Hobby(
                name: "Meditation & Mindfulness",
                description: "Develop inner peace and awareness through various meditation techniques.",
                category: .wellness,
                difficulty: .beginner,
                estimatedTimeToLearn: 30,
                requiredMaterials: ["Comfortable cushion", "Quiet space", "Timer or app"],
                benefits: ["Stress reduction", "Better focus", "Emotional regulation", "Better sleep"],
                iconName: "heart.fill",
                imageNames: ["meditation1", "meditation2"],
                tags: ["peaceful", "healthy", "mindful", "spiritual"],
                popularity: 0.82,
                costLevel: .free,
                isIndoor: true,
                isOutdoor: true,
                minAge: 8,
                maxGroupSize: 20
            ),
            Hobby(
                name: "Board Game Design",
                description: "Create engaging games that bring people together through strategic thinking and fun.",
                category: .gaming,
                difficulty: .advanced,
                estimatedTimeToLearn: 100,
                requiredMaterials: ["Paper", "Cardboard", "Art supplies", "Prototyping materials"],
                benefits: ["Game theory", "Creative thinking", "Social interaction", "Entrepreneurship"],
                iconName: "gamecontroller.fill",
                imageNames: ["boardgame1", "boardgame2"],
                tags: ["creative", "strategic", "social", "innovative"],
                popularity: 0.58,
                costLevel: .low,
                isIndoor: true,
                isOutdoor: false,
                minAge: 16,
                maxGroupSize: 6
            )
        ]
        
        updateFeaturedAndTrending()
    }
    
    private func updateFeaturedAndTrending() {
        featuredHobbies = Array(hobbies.shuffled().prefix(4))
        trendingHobbies = getTrendingHobbies()
    }
}
