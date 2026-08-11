import SwiftUI

struct PlanetOrbitView: View {
    var planetDiameter: CGFloat = 120
    var rocketSize: CGFloat = 28
    var orbitGap: CGFloat = 24
    var orbitDuration: Double = 6

    @State private var angle: Double = 0

    private var orbitRadius: CGFloat {
        planetDiameter / 2 + orbitGap
    }

    private var containerSize: CGFloat {
        (orbitRadius + rocketSize / 2) * 2
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.cyan, .blue, .indigo],
                        center: .topLeading,
                        startRadius: 1,
                        endRadius: planetDiameter
                    )
                )
                .frame(width: planetDiameter, height: planetDiameter)

            Image(systemName: "paperplane.fill")
                .resizable()
                .scaledToFit()
                .frame(width: rocketSize, height: rocketSize)
                .foregroundStyle(.white)
                .rotationEffect(.degrees(45))
                .offset(y: -orbitRadius)
        }
        .frame(width: containerSize, height: containerSize)
        .rotationEffect(.degrees(angle))
        .onAppear {
            withAnimation(.linear(duration: orbitDuration).repeatForever(autoreverses: false)) {
                angle = 360
            }
        }
    }
}

#Preview {
    PlanetOrbitView()
}
