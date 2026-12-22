import SwiftUI

extension EnvironmentValues {
    /// Offscreen rendering cannot draw Liquid Glass, so snapshots use a flat stand-in.
    @Entry var usesFlatGlass = false
}
