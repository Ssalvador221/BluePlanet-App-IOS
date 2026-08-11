import SwiftUI

struct SplashView: View {
    private let onFinished: () -> Void

    init(onFinished: @escaping () -> Void) {
        self.onFinished = onFinished
    }

    var body: some View {
        VStack(spacing: 24) {
            PlanetOrbitView(planetDiameter: 140, rocketSize: 32, orbitGap: 28, orbitDuration: 6)

            Text("BluePlanet")
                .font(.largeTitle.bold())
        }
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            onFinished()
        }
    }
}

#Preview {
    SplashView(onFinished: {})
}
