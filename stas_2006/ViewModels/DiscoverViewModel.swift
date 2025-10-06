//
//  DiscoverViewModel.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class DiscoverViewModel: ObservableObject {
    @Published var allHobbies: [Hobby] = []
    @Published var filteredHobbies: [Hobby] = []
    @Published var trendingHobbies: [Hobby] = []
    @Published var categories: [HobbyCategory] = HobbyCategory.allCases
    @Published var searchText: String = ""
    @Published var selectedCategory: HobbyCategory?
    @Published var selectedDifficulty: DifficultyLevel?
    @Published var selectedCostLevel: CostLevel?
    @Published var isIndoorOnly: Bool?
    @Published var showFilters: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let hobbyService: HobbyService
    private let userService: UserService
    private var cancellables = Set<AnyCancellable>()
    
    init(hobbyService: HobbyService, userService: UserService) {
        self.hobbyService = hobbyService
        self.userService = userService
        
        setupBindings()
        loadHobbies()
    }
    
    private func setupBindings() {
        // Listen to hobby service changes
        hobbyService.$hobbies
            .assign(to: \.allHobbies, on: self)
            .store(in: &cancellables)
        
        hobbyService.$trendingHobbies
            .assign(to: \.trendingHobbies, on: self)
            .store(in: &cancellables)
        
        // Set up search and filter pipeline
        Publishers.CombineLatest4(
            $searchText.debounce(for: .milliseconds(300), scheduler: RunLoop.main),
            $selectedCategory,
            $selectedDifficulty,
            $selectedCostLevel
        )
        .combineLatest($isIndoorOnly)
        .map { [weak self] (searchAndFilters, isIndoor) in
            self?.applyFilters(
                searchText: searchAndFilters.0,
                category: searchAndFilters.1,
                difficulty: searchAndFilters.2,
                costLevel: searchAndFilters.3,
                isIndoor: isIndoor
            ) ?? []
        }
        .assign(to: \.filteredHobbies, on: self)
        .store(in: &cancellables)
    }
    
    private func loadHobbies() {
        isLoading = true
        errorMessage = nil
        
        // Hobbies are loaded automatically through the service binding
        filteredHobbies = allHobbies
        
        isLoading = false
    }
    
    private func applyFilters(searchText: String, category: HobbyCategory?, 
                            difficulty: DifficultyLevel?, costLevel: CostLevel?, 
                            isIndoor: Bool?) -> [Hobby] {
        var filtered = allHobbies
        
        // Apply search filter
        if !searchText.isEmpty {
            filtered = hobbyService.searchHobbies(query: searchText)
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
        if let costLevel = costLevel {
            filtered = filtered.filter { $0.costLevel == costLevel }
        }
        
        // Apply indoor/outdoor filter
        if let isIndoor = isIndoor {
            filtered = filtered.filter { $0.isIndoor == isIndoor }
        }
        
        return filtered
    }
    
    func clearFilters() {
        selectedCategory = nil
        selectedDifficulty = nil
        selectedCostLevel = nil
        isIndoorOnly = nil
        searchText = ""
    }
    
    func toggleBookmark(for hobbyId: UUID) {
        hobbyService.toggleBookmark(for: hobbyId)
    }
    
    func getHobbiesForCategory(_ category: HobbyCategory) -> [Hobby] {
        return hobbyService.getHobbiesByCategory(category)
    }
    
    func getBookmarkedHobbies() -> [Hobby] {
        return hobbyService.getBookmarkedHobbies()
    }
    
    func getSuggestedHobbies() -> [Hobby] {
        guard let user = userService.currentUser else {
            return Array(allHobbies.shuffled().prefix(6))
        }
        return hobbyService.suggestHobbies(for: user, count: 6)
    }
    
    func getPopularHobbies() -> [Hobby] {
        return allHobbies
            .sorted { $0.popularity > $1.popularity }
            .prefix(8)
            .map { $0 }
    }
    
    func getBeginnerFriendlyHobbies() -> [Hobby] {
        return allHobbies
            .filter { $0.difficulty == .beginner }
            .sorted { $0.popularity > $1.popularity }
            .prefix(6)
            .map { $0 }
    }
    
    func getFreeHobbies() -> [Hobby] {
        return allHobbies
            .filter { $0.costLevel == .free }
            .sorted { $0.popularity > $1.popularity }
            .prefix(6)
            .map { $0 }
    }
    
    func getIndoorHobbies() -> [Hobby] {
        return allHobbies
            .filter { $0.isIndoor && !$0.isOutdoor }
            .sorted { $0.popularity > $1.popularity }
            .prefix(6)
            .map { $0 }
    }
    
    func getOutdoorHobbies() -> [Hobby] {
        return allHobbies
            .filter { $0.isOutdoor }
            .sorted { $0.popularity > $1.popularity }
            .prefix(6)
            .map { $0 }
    }
    
    func refreshData() {
        loadHobbies()
    }
    
    func hasActiveFilters() -> Bool {
        return selectedCategory != nil || 
               selectedDifficulty != nil || 
               selectedCostLevel != nil || 
               isIndoorOnly != nil || 
               !searchText.isEmpty
    }
    
    func getFilterSummary() -> String {
        var filters: [String] = []
        
        if let category = selectedCategory {
            filters.append(category.rawValue)
        }
        
        if let difficulty = selectedDifficulty {
            filters.append(difficulty.rawValue)
        }
        
        if let costLevel = selectedCostLevel {
            filters.append(costLevel.rawValue)
        }
        
        if let isIndoor = isIndoorOnly {
            filters.append(isIndoor ? "Indoor" : "Outdoor")
        }
        
        if !searchText.isEmpty {
            filters.append("'\(searchText)'")
        }
        
        if filters.isEmpty {
            return "All Hobbies"
        } else if filters.count == 1 {
            return filters[0]
        } else {
            return filters.joined(separator: " • ")
        }
    }
    
    func getCategoryStats() -> [CategoryStat] {
        var stats: [CategoryStat] = []
        
        for category in HobbyCategory.allCases {
            let hobbies = getHobbiesForCategory(category)
            let averageDifficulty = getAverageDifficulty(for: hobbies)
            let averageCost = getAverageCost(for: hobbies)
            
            stats.append(CategoryStat(
                category: category,
                count: hobbies.count,
                averageDifficulty: averageDifficulty,
                averageCost: averageCost,
                popularity: hobbies.map { $0.popularity }.reduce(0, +) / Double(hobbies.count)
            ))
        }
        
        return stats.sorted { $0.count > $1.count }
    }
    
    private func getAverageDifficulty(for hobbies: [Hobby]) -> DifficultyLevel {
        guard !hobbies.isEmpty else { return .beginner }
        
        let difficultyValues = hobbies.map { hobby -> Int in
            switch hobby.difficulty {
            case .beginner: return 1
            case .intermediate: return 2
            case .advanced: return 3
            }
        }
        
        let average = difficultyValues.reduce(0, +) / difficultyValues.count
        
        switch average {
        case 1: return .beginner
        case 2: return .intermediate
        default: return .advanced
        }
    }
    
    private func getAverageCost(for hobbies: [Hobby]) -> CostLevel {
        guard !hobbies.isEmpty else { return .free }
        
        let costValues = hobbies.map { hobby -> Int in
            switch hobby.costLevel {
            case .free: return 0
            case .low: return 1
            case .medium: return 2
            case .high: return 3
            }
        }
        
        let average = costValues.reduce(0, +) / costValues.count
        
        switch average {
        case 0: return .free
        case 1: return .low
        case 2: return .medium
        default: return .high
        }
    }
}

struct CategoryStat: Identifiable {
    let id = UUID()
    let category: HobbyCategory
    let count: Int
    let averageDifficulty: DifficultyLevel
    let averageCost: CostLevel
    let popularity: Double
}
