//
//  CommunityPost.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import Foundation

struct CommunityPost: Identifiable, Codable {
    let id = UUID()
    let authorId: UUID
    let authorName: String
    let authorProfileImage: String
    let title: String
    let content: String
    let category: HobbyCategory
    let postType: PostType
    let createdDate: Date
    let updatedDate: Date?
    let imageNames: [String]
    let tags: [String]
    let likes: Int
    var comments: [Comment]
    let isBookmarked: Bool
    let difficulty: DifficultyLevel?
    let estimatedTime: TimeInterval? // for tutorials/guides
    
    // User interaction
    var isLiked: Bool = false
    var userBookmarked: Bool = false
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdDate, relativeTo: Date())
    }
    
    var readingTime: String {
        let wordCount = content.components(separatedBy: .whitespacesAndNewlines).count
        let wordsPerMinute = 200
        let minutes = max(1, wordCount / wordsPerMinute)
        return "\(minutes) min read"
    }
}

enum PostType: String, CaseIterable, Codable {
    case question = "Question"
    case tip = "Tip"
    case showcase = "Showcase"
    case tutorial = "Tutorial"
    case review = "Review"
    case discussion = "Discussion"
    case help = "Help Needed"
    case inspiration = "Inspiration"
    
    var iconName: String {
        switch self {
        case .question: return "questionmark.circle.fill"
        case .tip: return "lightbulb.fill"
        case .showcase: return "star.fill"
        case .tutorial: return "book.fill"
        case .review: return "star.circle.fill"
        case .discussion: return "bubble.left.and.bubble.right.fill"
        case .help: return "hand.raised.fill"
        case .inspiration: return "sparkles"
        }
    }
    
    var color: String {
        switch self {
        case .question: return "#3cc45b"
        case .tip: return "#fcc418"
        case .showcase: return "#ff6b6b"
        case .tutorial: return "#4ecdc4"
        case .review: return "#45b7d1"
        case .discussion: return "#6c5ce7"
        case .help: return "#e17055"
        case .inspiration: return "#fd79a8"
        }
    }
}

struct Comment: Identifiable, Codable {
    let id = UUID()
    let authorId: UUID
    let authorName: String
    let authorProfileImage: String
    let content: String
    let createdDate: Date
    let likes: Int
    var replies: [Reply]
    
    // User interaction
    var isLiked: Bool = false
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdDate, relativeTo: Date())
    }
}

struct Reply: Identifiable, Codable {
    let id = UUID()
    let authorId: UUID
    let authorName: String
    let authorProfileImage: String
    let content: String
    let createdDate: Date
    let likes: Int
    
    // User interaction
    var isLiked: Bool = false
    
    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdDate, relativeTo: Date())
    }
}

struct CommunityStats: Codable {
    let totalPosts: Int
    let totalMembers: Int
    let activeToday: Int
    let topCategories: [HobbyCategory]
    let trendingTags: [String]
}
