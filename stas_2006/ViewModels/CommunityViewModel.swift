//
//  CommunityViewModel.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class CommunityViewModel: ObservableObject {
    @Published var posts: [CommunityPost] = []
    @Published var filteredPosts: [CommunityPost] = []
    @Published var featuredPosts: [CommunityPost] = []
    @Published var trendingPosts: [CommunityPost] = []
    @Published var bookmarkedPosts: [CommunityPost] = []
    @Published var userPosts: [CommunityPost] = []
    @Published var communityStats: CommunityStats
    @Published var selectedFilter: PostFilter = .recent
    @Published var selectedCategory: HobbyCategory?
    @Published var selectedPostType: PostType?
    @Published var searchText: String = ""
    @Published var showingCreatePost: Bool = false
    @Published var showingFilters: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let communityService: CommunityService
    private let userService: UserService
    private var cancellables = Set<AnyCancellable>()
    
    init(communityService: CommunityService, userService: UserService) {
        self.communityService = communityService
        self.userService = userService
        self.communityStats = communityService.communityStats
        
        setupBindings()
        loadCommunityData()
    }
    
    private func setupBindings() {
        communityService.$posts
            .assign(to: \.posts, on: self)
            .store(in: &cancellables)
        
        communityService.$bookmarkedPosts
            .assign(to: \.bookmarkedPosts, on: self)
            .store(in: &cancellables)
        
        communityService.$userPosts
            .assign(to: \.userPosts, on: self)
            .store(in: &cancellables)
        
        communityService.$communityStats
            .assign(to: \.communityStats, on: self)
            .store(in: &cancellables)
        
        // Set up filtering pipeline
        Publishers.CombineLatest4(
            $posts,
            $selectedFilter,
            $selectedCategory,
            $selectedPostType
        )
        .combineLatest($searchText.debounce(for: .milliseconds(300), scheduler: RunLoop.main))
        .map { [weak self] (postsAndFilters, searchText) in
            self?.applyFilters(
                posts: postsAndFilters.0,
                filter: postsAndFilters.1,
                category: postsAndFilters.2,
                postType: postsAndFilters.3,
                searchText: searchText
            ) ?? []
        }
        .assign(to: \.filteredPosts, on: self)
        .store(in: &cancellables)
    }
    
    private func loadCommunityData() {
        isLoading = true
        errorMessage = nil
        
        featuredPosts = communityService.getFeaturedPosts()
        trendingPosts = communityService.getTrendingPosts()
        
        isLoading = false
    }
    
    private func applyFilters(posts: [CommunityPost], filter: PostFilter, 
                            category: HobbyCategory?, postType: PostType?, 
                            searchText: String) -> [CommunityPost] {
        var filtered = posts
        
        // Apply search filter
        if !searchText.isEmpty {
            filtered = communityService.searchPosts(query: searchText)
        }
        
        // Apply category filter
        if let category = category {
            filtered = filtered.filter { $0.category == category }
        }
        
        // Apply post type filter
        if let postType = postType {
            filtered = filtered.filter { $0.postType == postType }
        }
        
        // Apply main filter
        switch filter {
        case .recent:
            filtered = filtered.sorted { $0.createdDate > $1.createdDate }
        case .popular:
            filtered = filtered.sorted { $0.likes > $1.likes }
        case .trending:
            // Trending based on recent engagement
            filtered = filtered
                .filter { Calendar.current.dateComponents([.day], from: $0.createdDate, to: Date()).day ?? 0 <= 7 }
                .sorted { $0.likes + $0.comments.count > $1.likes + $1.comments.count }
        case .bookmarked:
            filtered = bookmarkedPosts
        case .myPosts:
            filtered = userPosts
        case .questions:
            filtered = filtered.filter { $0.postType == .question || $0.postType == .help }
        case .tutorials:
            filtered = filtered.filter { $0.postType == .tutorial || $0.postType == .tip }
        case .showcase:
            filtered = filtered.filter { $0.postType == .showcase || $0.postType == .inspiration }
        }
        
        return filtered
    }
    
    func createPost(title: String, content: String, category: HobbyCategory, 
                   postType: PostType, tags: [String], imageNames: [String] = [],
                   difficulty: DifficultyLevel? = nil, estimatedTime: TimeInterval? = nil) {
        guard let user = userService.currentUser else { return }
        
        _ = communityService.createPost(
            title: title,
            content: content,
            category: category,
            postType: postType,
            tags: tags,
            imageNames: imageNames,
            difficulty: difficulty,
            estimatedTime: estimatedTime,
            author: user
        )
        
        // Refresh featured and trending posts
        featuredPosts = communityService.getFeaturedPosts()
        trendingPosts = communityService.getTrendingPosts()
    }
    
    func toggleLike(for postId: UUID) {
        communityService.toggleLike(for: postId)
    }
    
    func toggleBookmark(for postId: UUID) {
        communityService.toggleBookmark(for: postId)
    }
    
    func addComment(to postId: UUID, content: String) {
        guard let user = userService.currentUser else { return }
        communityService.addComment(to: postId, content: content, author: user)
    }
    
    func addReply(to commentId: UUID, in postId: UUID, content: String) {
        guard let user = userService.currentUser else { return }
        communityService.addReply(to: commentId, in: postId, content: content, author: user)
    }
    
    func getPostsByCategory(_ category: HobbyCategory) -> [CommunityPost] {
        return communityService.getPostsByCategory(category)
    }
    
    func getPostsByType(_ type: PostType) -> [CommunityPost] {
        return communityService.getPostsByType(type)
    }
    
    func getRecommendedPosts() -> [CommunityPost] {
        guard let user = userService.currentUser else {
            return Array(posts.shuffled().prefix(5))
        }
        return communityService.getRecommendedPosts(for: user)
    }
    
    func clearFilters() {
        selectedCategory = nil
        selectedPostType = nil
        searchText = ""
        selectedFilter = .recent
    }
    
    func hasActiveFilters() -> Bool {
        return selectedCategory != nil || 
               selectedPostType != nil || 
               !searchText.isEmpty ||
               selectedFilter != .recent
    }
    
    func getFilterSummary() -> String {
        var filters: [String] = []
        
        if selectedFilter != .recent {
            filters.append(selectedFilter.rawValue)
        }
        
        if let category = selectedCategory {
            filters.append(category.rawValue)
        }
        
        if let postType = selectedPostType {
            filters.append(postType.rawValue)
        }
        
        if !searchText.isEmpty {
            filters.append("'\(searchText)'")
        }
        
        if filters.isEmpty {
            return "Recent Posts"
        } else {
            return filters.joined(separator: " • ")
        }
    }
    
    func refreshData() {
        loadCommunityData()
    }
    
    func showCreatePost() {
        showingCreatePost = true
    }
    
    func hideCreatePost() {
        showingCreatePost = false
    }
    
    func getEngagementStats(for post: CommunityPost) -> EngagementStats {
        let totalReplies = post.comments.reduce(0) { $0 + $1.replies.count }
        let totalComments = post.comments.count + totalReplies
        
        return EngagementStats(
            likes: post.likes,
            comments: totalComments,
            bookmarks: post.isBookmarked ? 1 : 0, // Simplified
            engagementRate: Double(post.likes + totalComments) / max(Double(communityStats.totalMembers), 1.0)
        )
    }
    
    func getTopContributors() -> [ContributorStats] {
        let authorStats = Dictionary(grouping: posts, by: { $0.authorName })
            .mapValues { posts in
                ContributorStats(
                    name: posts.first?.authorName ?? "",
                    profileImage: posts.first?.authorProfileImage ?? "person.circle.fill",
                    postsCount: posts.count,
                    totalLikes: posts.reduce(0) { $0 + $1.likes },
                    totalComments: posts.reduce(0) { $0 + $1.comments.count }
                )
            }
        
        return Array(authorStats.values)
            .sorted { $0.totalLikes > $1.totalLikes }
            .prefix(5)
            .map { $0 }
    }
    
    func getTrendingTags() -> [String] {
        return communityStats.trendingTags
    }
    
    func getPopularCategories() -> [HobbyCategory] {
        return communityStats.topCategories
    }
    
    func getCommunityInsights() -> CommunityInsights {
        let totalEngagement = posts.reduce(0) { $0 + $1.likes + $1.comments.count }
        let averageEngagement = posts.isEmpty ? 0 : Double(totalEngagement) / Double(posts.count)
        
        let postTypeDistribution = Dictionary(grouping: posts, by: { $0.postType })
            .mapValues { $0.count }
        
        let categoryDistribution = Dictionary(grouping: posts, by: { $0.category })
            .mapValues { $0.count }
        
        return CommunityInsights(
            totalPosts: posts.count,
            totalMembers: communityStats.totalMembers,
            activeToday: communityStats.activeToday,
            averageEngagement: averageEngagement,
            postTypeDistribution: postTypeDistribution,
            categoryDistribution: categoryDistribution,
            trendingTags: communityStats.trendingTags,
            topCategories: communityStats.topCategories
        )
    }
}

enum PostFilter: String, CaseIterable {
    case recent = "Recent"
    case popular = "Popular"
    case trending = "Trending"
    case bookmarked = "Bookmarked"
    case myPosts = "My Posts"
    case questions = "Questions"
    case tutorials = "Tutorials"
    case showcase = "Showcase"
}

struct EngagementStats {
    let likes: Int
    let comments: Int
    let bookmarks: Int
    let engagementRate: Double
}

struct ContributorStats: Identifiable {
    let id = UUID()
    let name: String
    let profileImage: String
    let postsCount: Int
    let totalLikes: Int
    let totalComments: Int
}

struct CommunityInsights {
    let totalPosts: Int
    let totalMembers: Int
    let activeToday: Int
    let averageEngagement: Double
    let postTypeDistribution: [PostType: Int]
    let categoryDistribution: [HobbyCategory: Int]
    let trendingTags: [String]
    let topCategories: [HobbyCategory]
}
