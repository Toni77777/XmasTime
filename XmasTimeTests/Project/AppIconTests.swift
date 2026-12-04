import AppKit
import Testing

@Test func theBundleCarriesTheAppIcon() throws {
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleIconName") as? String == "AppIcon")
    let grid = pixels(of: try #require(Bundle.main.image(forResource: "AppIcon")), side: 64)
    #expect(grid[2, 2].a == 0)                                                    // the standard margin around the shape
    #expect(grid[12, 32].a > 0.99 && grid[12, 32].b > grid[12, 32].r + 0.2)      // the deep-blue ground
    #expect(grid.brightest(aroundX: 32, y: 22, radius: 2) > 0.7)                  // the upper arm of the flake
}
