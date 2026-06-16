//
//  AgriStart_Chicken_FarmApp.swift
//  AgriStart Chicken Farm
//
//  Created by User on 15.06.2026.
//

import SwiftUI
import SwiftData

@main
struct AgriStart_Chicken_FarmApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [
            FinanceEntry.self,
            FarmDocument.self,
            FarmProfile.self,
            SchoolProgress.self
        ])
    }
}
