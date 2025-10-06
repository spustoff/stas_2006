//
//  HomeView.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel: HomeViewModel
    @Environment(\.colorScheme) var colorScheme
    
    init(hobbyService: HobbyService, eventService: EventService, progressService: ProgressService, userService: UserService) {
        self._viewModel = StateObject(wrappedValue: HomeViewModel(
            hobbyService: hobbyService,
            eventService: eventService,
            progressService: progressService,
            userService: userService
        ))
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                LazyVStack(spacing: 20) {
                    // Header Section
                    headerSection
                    
                    // Progress Overview
                    if viewModel.hasAnyProgress() {
                        progressOverviewSection
                    }
                    
                    // Featured Hobbies
                    featuredHobbiesSection
                    
                    // Suggested Hobbies
                    suggestedHobbiesSection
                    
                    // Upcoming Events
                    upcomingEventsSection
                    
                    // Recent Achievements
                    if !viewModel.recentAchievements.isEmpty {
                        recentAchievementsSection
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 100) // Account for tab bar
            }
            .background(Color("BackgroundColor"))
            .navigationTitle("HobbyRoad Hub")
            .navigationBarTitleDisplayMode(.large)
            .preferredColorScheme(.dark)
            .refreshable {
                viewModel.refreshData()
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.getGreeting())
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(Color("TextColor"))
                    
                    Text(viewModel.getMotivationalMessage())
                        .font(.subheadline)
                        .foregroundColor(Color("TextColor").opacity(0.8))
                }
                
                Spacer()
                
                // Profile Image
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(Color("AccentColor"))
            }
            
            // Progress Summary
            if viewModel.hasAnyProgress() {
            Text(viewModel.getProgressSummary())
                .font(.caption)
                .foregroundColor(Color("TextColor").opacity(0.7))
                .padding(.top, 4)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("ElementColor").opacity(0.1))
        )
    }
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(Color("TextColor"))
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForEach(viewModel.getQuickActions()) { action in
                    quickActionCard(action)
                }
            }
        }
    }
    
    private func quickActionCard(_ action: QuickAction) -> some View {
        Button(action: {
            // Handle action
        }) {
            HStack(spacing: 12) {
                Image(systemName: action.icon)
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(Color(hex: action.color))
                    )
                
                Text(action.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(Color("TextColor"))
                
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color("ElementColor").opacity(0.1))
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var progressOverviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Progress")
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(Color("TextColor"))
            
            HStack(spacing: 16) {
                // Streak
                progressCard(
                    title: "Current Streak",
                    value: "\(viewModel.currentStreak)",
                    subtitle: "days",
                    icon: "flame.fill",
                    color: "#fcc418"
                )
                
                // Monthly Hours
                progressCard(
                    title: "This Month",
                    value: String(format: "%.1f", viewModel.totalHoursThisMonth),
                    subtitle: "hours",
                    icon: "clock.fill",
                    color: "#3cc45b"
                )
            }
            
            Text(viewModel.getStreakMessage())
                .font(.caption)
                .foregroundColor(Color("TextColor").opacity(0.7))
                .padding(.top, 4)
        }
    }
    
    private func progressCard(title: String, value: String, subtitle: String, icon: String, color: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(Color(hex: color))
                
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(Color("TextColor"))
            
            Text(title)
                .font(.caption)
                .foregroundColor(Color("TextColor").opacity(0.8))
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(Color("TextColor").opacity(0.6))
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("ElementColor").opacity(0.1))
        )
    }
    
    private var featuredHobbiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Featured Hobbies")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                
                Spacer()
                
                Button("See All") {
                    // Navigate to discover
                }
                .font(.subheadline)
                .foregroundColor(Color("AccentColor"))
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(viewModel.featuredHobbies) { hobby in
                        hobbyCard(hobby)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.horizontal, -16)
        }
    }
    
    private var suggestedHobbiesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Suggested for You")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                
                Spacer()
                
                Button("Refresh") {
                    viewModel.refreshData()
                }
                .font(.subheadline)
                .foregroundColor(Color("AccentColor"))
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                ForEach(viewModel.suggestedHobbies) { hobby in
                    compactHobbyCard(hobby)
                }
            }
        }
    }
    
    private var upcomingEventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Upcoming Events")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                
                Spacer()
                
                Button("See All") {
                    // Navigate to events
                }
                .font(.subheadline)
                .foregroundColor(Color("AccentColor"))
            }
            
            if viewModel.upcomingEvents.isEmpty {
                Text("No upcoming events")
                    .font(.subheadline)
                    .foregroundColor(Color("TextColor").opacity(0.7))
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color("ElementColor").opacity(0.1))
                    )
            } else {
                ForEach(viewModel.upcomingEvents) { event in
                    eventCard(event)
                }
            }
        }
    }
    
    private var recentAchievementsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Achievements")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                
                Spacer()
                
                Button("View All") {
                    // Navigate to progress/achievements
                }
                .font(.subheadline)
                .foregroundColor(Color("AccentColor"))
            }
            
            ForEach(viewModel.recentAchievements) { achievement in
                achievementCard(achievement)
            }
        }
    }
    
    private func hobbyCard(_ hobby: Hobby) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: hobby.iconName)
                    .font(.title2)
                    .foregroundColor(Color(hex: hobby.category.color))
                
                Spacer()
                
                Button(action: {
                    viewModel.toggleHobbyBookmark(hobby.id)
                }) {
                    Image(systemName: hobby.isBookmarked ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundColor(hobby.isBookmarked ? .red : .secondary)
                }
            }
            
            Text(hobby.name)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(Color("TextColor"))
                .lineLimit(2)
            
            Text(hobby.description)
                .font(.caption)
                .foregroundColor(Color("TextColor").opacity(0.8))
                .lineLimit(3)
            
            HStack {
                Label(hobby.difficulty.rawValue, systemImage: "star.fill")
                    .font(.caption2)
                    .foregroundColor(Color("TextColor").opacity(0.6))
                
                Spacer()
                
                Label(hobby.costLevel.rawValue, systemImage: hobby.costLevel.iconName)
                    .font(.caption2)
                    .foregroundColor(Color("TextColor").opacity(0.6))
            }
        }
        .padding()
        .frame(width: 200, height: 160)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color("ElementColor").opacity(0.1))
        )
    }
    
    private func compactHobbyCard(_ hobby: Hobby) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: hobby.iconName)
                    .font(.title3)
                    .foregroundColor(Color(hex: hobby.category.color))
                
                Spacer()
                
                Button(action: {
                    viewModel.toggleHobbyBookmark(hobby.id)
                }) {
                    Image(systemName: hobby.isBookmarked ? "heart.fill" : "heart")
                        .font(.caption)
                        .foregroundColor(hobby.isBookmarked ? .red : .secondary)
                }
            }
            
            Text(hobby.name)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(Color("TextColor"))
                .lineLimit(2)
            
            Text(hobby.category.rawValue)
                .font(.caption2)
                .foregroundColor(Color("TextColor").opacity(0.7))
        }
        .padding(12)
        .frame(height: 80)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("ElementColor").opacity(0.1))
        )
    }
    
    private func eventCard(_ event: Event) -> some View {
        HStack(spacing: 12) {
            VStack {
                Image(systemName: event.category.iconName)
                    .font(.title2)
                    .foregroundColor(Color(hex: event.category.color))
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(Color(hex: event.category.color).opacity(0.1))
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                    .lineLimit(1)
                
                Text(event.formattedDate)
                    .font(.caption)
                    .foregroundColor(Color("TextColor").opacity(0.8))
                
                Text(event.location.name)
                    .font(.caption)
                    .foregroundColor(Color("TextColor").opacity(0.8))
                    .lineLimit(1)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(event.formattedCost)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("AccentColor"))
                
                Button(action: {
                    viewModel.toggleEventBookmark(event.id)
                }) {
                    Image(systemName: event.isBookmarked ? "bookmark.fill" : "bookmark")
                        .font(.caption)
                        .foregroundColor(event.isBookmarked ? Color("AccentColor") : .secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("ElementColor").opacity(0.1))
        )
    }
    
    private func achievementCard(_ achievement: Achievement) -> some View {
        HStack(spacing: 12) {
            Image(systemName: achievement.iconName)
                .font(.title2)
                .foregroundColor(Color("AccentColor"))
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(Color("AccentColor").opacity(0.1))
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(achievement.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(Color("TextColor"))
                
                Text(achievement.description)
                    .font(.caption)
                    .foregroundColor(Color("TextColor").opacity(0.8))
                    .lineLimit(2)
            }
            
            Spacer()
            
            Text(achievement.unlockedDate, style: .relative)
                .font(.caption2)
                .foregroundColor(Color("TextColor").opacity(0.6))
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color("AccentColor").opacity(0.05))
        )
    }
}

// Color extension for hex colors
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

#Preview {
    HomeView(
        hobbyService: HobbyService(),
        eventService: EventService(),
        progressService: ProgressService(),
        userService: UserService()
    )
}
