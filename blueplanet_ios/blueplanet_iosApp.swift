//
//  blueplanet_iosApp.swift
//  blueplanet_ios
//
//  Created by João Salvador Rizzo on 10/08/26.
//

import SwiftUI
import FirebaseCore

@main
struct blueplanet_iosApp: App {
    @State private var container: AppContainer

    init() {
        FirebaseApp.configure()
        _container = State(initialValue: AppContainer())
    }

    var body: some Scene {
        WindowGroup {
            AppNavigationView()
                .environment(container)
        }
    }
}
