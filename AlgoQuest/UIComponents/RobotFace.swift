import SwiftUI

/// Bolt, the robot teacher, in SwiftUI screens.
struct RobotFace: View {
    var mood: PixelArt.Face = .calm
    var size: CGFloat = 60

    var body: some View {
        PixelImage(image: PixelArt.robot(mood), height: size)
    }
}
