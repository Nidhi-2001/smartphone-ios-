// assig_10App.swift
import SwiftUI
import CoreData
import FirebaseCore
class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()
    return true
  }
}
@main
struct assig_10App: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    let persistence = PersistenceController.shared
    
    init() {
    
            // Seed sample data on first launch
            let context = persistence.container.viewContext
            SampleDataSeeder.shared.seedDataIfNeeded(context: context)
      }

    var body: some Scene {
        WindowGroup {
            SplashView()
                .environment(\.managedObjectContext, persistence.container.viewContext)
        }
    }
}
