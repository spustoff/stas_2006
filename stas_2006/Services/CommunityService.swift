//
//  CommunityService.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation
import Combine

class CommunityService: ObservableObject {
    @Published var posts: [CommunityPost] = []
    @Published var bookmarkedPosts: [CommunityPost] = []
    @Published var userPosts: [CommunityPost] = []
    @Published var communityStats: CommunityStats
    
    private let userDefaults = UserDefaults.standard
    private let postsKey = "CommunityPosts"
    private let bookmarkedPostsKey = "BookmarkedPosts"
    private let userPostsKey = "UserPosts"
    
    init() {
        self.communityStats = CommunityStats(
            totalPosts: 0,
            totalMembers: 1250,
            activeToday: 89,
            topCategories: [.arts, .photography, .cooking, .gardening, .sports],
            trendingTags: ["beginner-friendly", "diy", "sustainable", "creative", "fitness"]
        )
        loadSamplePosts()
        loadPosts()
        updateStats()
    }
    
    // MARK: - Post Management
    func createPost(title: String, content: String, category: HobbyCategory, postType: PostType, 
                   tags: [String], imageNames: [String] = [], difficulty: DifficultyLevel? = nil,
                   estimatedTime: TimeInterval? = nil, author: User) -> CommunityPost {
        let post = CommunityPost(
            authorId: author.id,
            authorName: author.name,
            authorProfileImage: author.profileImageName,
            title: title,
            content: content,
            category: category,
            postType: postType,
            createdDate: Date(),
            updatedDate: nil,
            imageNames: imageNames,
            tags: tags,
            likes: 0,
            comments: [],
            isBookmarked: false,
            difficulty: difficulty,
            estimatedTime: estimatedTime
        )
        
        posts.insert(post, at: 0) // Add to beginning for newest first
        userPosts.append(post)
        updateStats()
        savePosts()
        
        return post
    }
    
    func updatePost(_ post: CommunityPost) {
        if let index = posts.firstIndex(where: { $0.id == post.id }) {
            let updatedPost = post
            // updatedPost.updatedDate = Date() // Would need to modify the struct
            posts[index] = updatedPost
            
            if let userIndex = userPosts.firstIndex(where: { $0.id == post.id }) {
                userPosts[userIndex] = updatedPost
            }
            
            savePosts()
        }
    }
    
    func deletePost(_ post: CommunityPost) {
        posts.removeAll { $0.id == post.id }
        userPosts.removeAll { $0.id == post.id }
        bookmarkedPosts.removeAll { $0.id == post.id }
        updateStats()
        savePosts()
    }
    
    // MARK: - Post Interaction
    func toggleLike(for postId: UUID) {
        if let index = posts.firstIndex(where: { $0.id == postId }) {
            posts[index].isLiked.toggle()
            // In a real app, this would update the server
            savePosts()
        }
    }
    
    func toggleBookmark(for postId: UUID) {
        if let index = posts.firstIndex(where: { $0.id == postId }) {
            posts[index].userBookmarked.toggle()
            
            if posts[index].userBookmarked {
                bookmarkedPosts.append(posts[index])
            } else {
                bookmarkedPosts.removeAll { $0.id == postId }
            }
            
            savePosts()
        }
    }
    
    func addComment(to postId: UUID, content: String, author: User) {
        if let index = posts.firstIndex(where: { $0.id == postId }) {
            let comment = Comment(
                authorId: author.id,
                authorName: author.name,
                authorProfileImage: author.profileImageName,
                content: content,
                createdDate: Date(),
                likes: 0,
                replies: []
            )
            
            posts[index].comments.append(comment)
            savePosts()
        }
    }
    
    func addReply(to commentId: UUID, in postId: UUID, content: String, author: User) {
        if let postIndex = posts.firstIndex(where: { $0.id == postId }),
           let commentIndex = posts[postIndex].comments.firstIndex(where: { $0.id == commentId }) {
            
            let reply = Reply(
                authorId: author.id,
                authorName: author.name,
                authorProfileImage: author.profileImageName,
                content: content,
                createdDate: Date(),
                likes: 0
            )
            
            posts[postIndex].comments[commentIndex].replies.append(reply)
            savePosts()
        }
    }
    
    // MARK: - Content Discovery
    func getPostsByCategory(_ category: HobbyCategory) -> [CommunityPost] {
        return posts.filter { $0.category == category }
    }
    
    func getPostsByType(_ type: PostType) -> [CommunityPost] {
        return posts.filter { $0.postType == type }
    }
    
    func getTrendingPosts(limit: Int = 10) -> [CommunityPost] {
        return posts
            .sorted { $0.likes > $1.likes }
            .prefix(limit)
            .map { $0 }
    }
    
    func getRecentPosts(limit: Int = 20) -> [CommunityPost] {
        return Array(posts.prefix(limit))
    }
    
    func getPopularPosts(timeframe: TimeInterval = 604800) -> [CommunityPost] { // Default: 1 week
        let cutoffDate = Date().addingTimeInterval(-timeframe)
        
        return posts
            .filter { $0.createdDate >= cutoffDate }
            .sorted { $0.likes > $1.likes }
            .prefix(10)
            .map { $0 }
    }
    
    func getFeaturedPosts() -> [CommunityPost] {
        // Featured posts could be determined by various factors
        return posts
            .filter { $0.postType == .tutorial || $0.postType == .showcase }
            .sorted { $0.likes > $1.likes }
            .prefix(5)
            .map { $0 }
    }
    
    // MARK: - Search and Filter
    func searchPosts(query: String) -> [CommunityPost] {
        guard !query.isEmpty else { return posts }
        
        return posts.filter { post in
            post.title.localizedCaseInsensitiveContains(query) ||
            post.content.localizedCaseInsensitiveContains(query) ||
            post.authorName.localizedCaseInsensitiveContains(query) ||
            post.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
    
    func filterPosts(category: HobbyCategory? = nil,
                    postType: PostType? = nil,
                    difficulty: DifficultyLevel? = nil,
                    tags: [String] = [],
                    dateRange: DateInterval? = nil) -> [CommunityPost] {
        return posts.filter { post in
            if let category = category, post.category != category { return false }
            if let postType = postType, post.postType != postType { return false }
            if let difficulty = difficulty, post.difficulty != difficulty { return false }
            if !tags.isEmpty {
                let postTags = Set(post.tags.map { $0.lowercased() })
                let filterTags = Set(tags.map { $0.lowercased() })
                if postTags.intersection(filterTags).isEmpty { return false }
            }
            if let dateRange = dateRange, !dateRange.contains(post.createdDate) { return false }
            return true
        }
    }
    
    // MARK: - Recommendations
    func getRecommendedPosts(for user: User, limit: Int = 10) -> [CommunityPost] {
        let userInterests = Set(user.preferences.interests)
        let userSkillLevels = user.skillLevels
        
        let scoredPosts = posts.compactMap { post -> (post: CommunityPost, score: Double)? in
            var score: Double = 0
            
            // Interest match
            if userInterests.contains(post.category) {
                score += 50
            }
            
            // Skill level match
            if let postDifficulty = post.difficulty,
               let userLevel = userSkillLevels[post.category.rawValue] {
                switch (userLevel, postDifficulty) {
                case (.beginner, .beginner), (.intermediate, .intermediate), (.advanced, .advanced):
                    score += 30
                case (.intermediate, .beginner), (.advanced, .intermediate):
                    score += 15
                default:
                    score -= 5
                }
            }
            
            // Post type preferences
            switch post.postType {
            case .tutorial, .tip:
                score += 20 // Educational content is valuable
            case .showcase, .inspiration:
                score += 15 // Inspirational content
            case .question, .help:
                score += 10 // Community engagement
            default:
                score += 5
            }
            
            // Engagement boost
            score += Double(post.likes) * 0.5
            score += Double(post.comments.count) * 2
            
            // Recency boost
            let daysSincePost = Calendar.current.dateComponents([.day], from: post.createdDate, to: Date()).day ?? 0
            if daysSincePost <= 7 {
                score += 10
            } else if daysSincePost <= 30 {
                score += 5
            }
            
            return (post, score)
        }
        
        return scoredPosts
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0.post }
    }
    
    // MARK: - Statistics
    private func updateStats() {
        communityStats = CommunityStats(
            totalPosts: posts.count,
            totalMembers: 1250 + posts.count / 10, // Simulate growing community
            activeToday: Int.random(in: 80...120),
            topCategories: getTopCategories(),
            trendingTags: getTrendingTags()
        )
    }
    
    private func getTopCategories() -> [HobbyCategory] {
        let categoryCounts = Dictionary(grouping: posts, by: { $0.category })
            .mapValues { $0.count }
        
        return categoryCounts
            .sorted { $0.value > $1.value }
            .prefix(5)
            .map { $0.key }
    }
    
    private func getTrendingTags() -> [String] {
        let allTags = posts.flatMap { $0.tags }
        let tagCounts = Dictionary(grouping: allTags, by: { $0 })
            .mapValues { $0.count }
        
        return tagCounts
            .sorted { $0.value > $1.value }
            .prefix(10)
            .map { $0.key }
    }
    
    // MARK: - Data Persistence
    private func savePosts() {
        if let encoded = try? JSONEncoder().encode(posts) {
            userDefaults.set(encoded, forKey: postsKey)
        }
        
        if let bookmarkedEncoded = try? JSONEncoder().encode(bookmarkedPosts) {
            userDefaults.set(bookmarkedEncoded, forKey: bookmarkedPostsKey)
        }
        
        if let userPostsEncoded = try? JSONEncoder().encode(userPosts) {
            userDefaults.set(userPostsEncoded, forKey: userPostsKey)
        }
    }
    
    private func loadPosts() {
        if let data = userDefaults.data(forKey: postsKey),
           let decoded = try? JSONDecoder().decode([CommunityPost].self, from: data) {
            self.posts = decoded
        }
        
        if let bookmarkedData = userDefaults.data(forKey: bookmarkedPostsKey),
           let decodedBookmarked = try? JSONDecoder().decode([CommunityPost].self, from: bookmarkedData) {
            self.bookmarkedPosts = decodedBookmarked
        }
        
        if let userPostsData = userDefaults.data(forKey: userPostsKey),
           let decodedUserPosts = try? JSONDecoder().decode([CommunityPost].self, from: userPostsData) {
            self.userPosts = decodedUserPosts
        }
    }
    
    // MARK: - Sample Data
    private func loadSamplePosts() {
        let sampleAuthors = [
            ("Alex Chen", "person.circle.fill"),
            ("Sarah Johnson", "person.circle.fill"),
            ("Mike Rodriguez", "person.circle.fill"),
            ("Emma Thompson", "person.circle.fill"),
            ("David Kim", "person.circle.fill")
        ]
        
        posts = [
            CommunityPost(
                authorId: UUID(),
                authorName: sampleAuthors[0].0,
                authorProfileImage: sampleAuthors[0].1,
                title: "My First Watercolor Painting Journey",
                content: "I started watercolor painting three months ago and wanted to share my progress! The key things I learned: 1) Start with simple subjects like fruits or flowers, 2) Don't be afraid of making mistakes - they often lead to happy accidents, 3) Invest in good paper - it makes a huge difference. Here's my latest piece of a sunset landscape. Any tips for improving my sky techniques?",
                category: .arts,
                postType: .showcase,
                createdDate: Calendar.current.date(byAdding: .hour, value: -2, to: Date()) ?? Date(),
                updatedDate: nil,
                imageNames: ["watercolor_progress1"],
                tags: ["watercolor", "beginner", "landscape", "progress"],
                likes: 23,
                comments: [
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[1].0,
                        authorProfileImage: sampleAuthors[1].1,
                        content: "Beautiful work! For skies, try wet-on-wet technique and work quickly while the paper is still damp.",
                        createdDate: Calendar.current.date(byAdding: .minute, value: -30, to: Date()) ?? Date(),
                        likes: 5,
                        replies: []
                    )
                ],
                isBookmarked: false,
                difficulty: .beginner,
                estimatedTime: nil
            ),
            CommunityPost(
                authorId: UUID(),
                authorName: sampleAuthors[1].0,
                authorProfileImage: sampleAuthors[1].1,
                title: "Urban Gardening in Small Spaces: 5 Essential Tips",
                content: "Living in a tiny apartment doesn't mean you can't have a thriving garden! Here are my top 5 tips for urban gardening:\n\n1. **Vertical is your friend** - Use wall-mounted planters and hanging baskets\n2. **Choose the right containers** - Ensure proper drainage\n3. **Start with herbs** - They're forgiving and useful\n4. **Know your light** - Track sun patterns in your space\n5. **Companion planting** - Maximize space with compatible plants\n\nI've been growing tomatoes, basil, and lettuce on my fire escape for two years now. Happy to answer any questions!",
                category: .gardening,
                postType: .tip,
                createdDate: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date(),
                updatedDate: nil,
                imageNames: ["urban_garden1", "urban_garden2"],
                tags: ["urban-gardening", "small-space", "apartment", "tips", "beginner-friendly"],
                likes: 45,
                comments: [
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[2].0,
                        authorProfileImage: sampleAuthors[2].1,
                        content: "This is so helpful! What kind of soil do you recommend for container gardening?",
                        createdDate: Calendar.current.date(byAdding: .hour, value: -8, to: Date()) ?? Date(),
                        likes: 3,
                        replies: [
                            Reply(
                                authorId: UUID(),
                                authorName: sampleAuthors[1].0,
                                authorProfileImage: sampleAuthors[1].1,
                                content: "I use a mix of potting soil with compost and perlite for drainage. Avoid garden soil in containers!",
                                createdDate: Calendar.current.date(byAdding: .hour, value: -6, to: Date()) ?? Date(),
                                likes: 2
                            )
                        ]
                    )
                ],
                isBookmarked: false,
                difficulty: .beginner,
                estimatedTime: 300
            ),
            CommunityPost(
                authorId: UUID(),
                authorName: sampleAuthors[2].0,
                authorProfileImage: sampleAuthors[2].1,
                title: "Need Help: Arduino Project Not Working",
                content: "I'm trying to build a simple LED controller with my Arduino Uno, but the LEDs aren't lighting up properly. I've checked the wiring multiple times and the code compiles without errors. The LEDs should fade in and out, but they just stay dim. Has anyone encountered this issue before? I'm using 220Ω resistors and the LEDs work fine when connected directly to power.",
                category: .technology,
                postType: .help,
                createdDate: Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date(),
                updatedDate: nil,
                imageNames: ["arduino_help1"],
                tags: ["arduino", "electronics", "troubleshooting", "led", "help-needed"],
                likes: 12,
                comments: [
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[3].0,
                        authorProfileImage: sampleAuthors[3].1,
                        content: "Check if you're using PWM pins (marked with ~). Regular digital pins can't do fading.",
                        createdDate: Calendar.current.date(byAdding: .hour, value: -18, to: Date()) ?? Date(),
                        likes: 8,
                        replies: []
                    ),
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[4].0,
                        authorProfileImage: sampleAuthors[4].1,
                        content: "Also double-check your analogWrite() values. They should be 0-255, not 0-1023.",
                        createdDate: Calendar.current.date(byAdding: .hour, value: -16, to: Date()) ?? Date(),
                        likes: 6,
                        replies: []
                    )
                ],
                isBookmarked: false,
                difficulty: .intermediate,
                estimatedTime: nil
            ),
            CommunityPost(
                authorId: UUID(),
                authorName: sampleAuthors[3].0,
                authorProfileImage: sampleAuthors[3].1,
                title: "Rock Climbing Progress: From Fear to 5.8!",
                content: "Six months ago, I was terrified of heights and couldn't even climb the easiest routes at my local gym. Today, I successfully completed my first 5.8 route! 🎉\n\nWhat helped me the most:\n• Started with bouldering to build confidence\n• Focused on technique over strength\n• Found a great climbing partner for encouragement\n• Practiced breathing techniques for anxiety\n• Celebrated small wins along the way\n\nTo anyone scared to start: take that first step! The climbing community is incredibly supportive and welcoming.",
                category: .sports,
                postType: .inspiration,
                createdDate: Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date(),
                updatedDate: nil,
                imageNames: ["climbing_progress1"],
                tags: ["rock-climbing", "progress", "inspiration", "fear", "achievement"],
                likes: 67,
                comments: [
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[0].0,
                        authorProfileImage: sampleAuthors[0].1,
                        content: "This is so inspiring! I've been thinking about trying climbing but I'm also afraid of heights.",
                        createdDate: Calendar.current.date(byAdding: .hour, value: -12, to: Date()) ?? Date(),
                        likes: 4,
                        replies: []
                    )
                ],
                isBookmarked: false,
                difficulty: .beginner,
                estimatedTime: nil
            ),
            CommunityPost(
                authorId: UUID(),
                authorName: sampleAuthors[4].0,
                authorProfileImage: sampleAuthors[4].1,
                title: "Sourdough Starter Troubleshooting Guide",
                content: "After two years of sourdough baking and helping dozens of friends get started, I've compiled the most common starter problems and solutions:\n\n**Problem: Starter smells like vinegar**\nSolution: It's hungry! Feed it more frequently or increase the flour ratio.\n\n**Problem: No bubbling activity**\nSolution: Check temperature (75-80°F is ideal), try different flour types, be patient.\n\n**Problem: Liquid on top (hooch)**\nSolution: Normal! Stir it in or pour it off, then feed as usual.\n\n**Problem: Mold (fuzzy, colored growth)**\nSolution: Unfortunately, start over. Prevention: keep clean utensils, regular feeding.\n\nRemember: sourdough is forgiving! Don't give up after one failed attempt.",
                category: .cooking,
                postType: .tutorial,
                createdDate: Calendar.current.date(byAdding: .day, value: -4, to: Date()) ?? Date(),
                updatedDate: nil,
                imageNames: ["sourdough_guide1", "sourdough_guide2"],
                tags: ["sourdough", "baking", "troubleshooting", "tutorial", "bread"],
                likes: 89,
                comments: [
                    Comment(
                        authorId: UUID(),
                        authorName: sampleAuthors[1].0,
                        authorProfileImage: sampleAuthors[1].1,
                        content: "This is incredibly helpful! Bookmarking for future reference. My starter has been sluggish lately.",
                        createdDate: Calendar.current.date(byAdding: .hour, value: -20, to: Date()) ?? Date(),
                        likes: 7,
                        replies: []
                    )
                ],
                isBookmarked: false,
                difficulty: .intermediate,
                estimatedTime: 480
            )
        ]
    }
}
