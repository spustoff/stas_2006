//
//  stas_2006App.swift
//  HobbyRoad Hub
//
//  Created by Вячеслав on 10/6/25.
//

import SwiftUI

@main
struct HobbyRoadHubApp: App {
    @StateObject private var userService = UserService()
    @StateObject private var hobbyService = HobbyService()
    @StateObject private var eventService = EventService()
    @StateObject private var progressService = ProgressService()
    @StateObject private var communityService = CommunityService()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(userService)
                .environmentObject(hobbyService)
                .environmentObject(eventService)
                .environmentObject(progressService)
                .environmentObject(communityService)
                .onAppear {
                    setupInitialData()
                }
        }
    }
    
    private func setupInitialData() {
        // Create sample user if none exists
        if userService.currentUser == nil {
            userService.createSampleUser()
        }
    }
}
