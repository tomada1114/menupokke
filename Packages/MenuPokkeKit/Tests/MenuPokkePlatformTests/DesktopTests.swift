import MenuPokkePlatform
import MenuPokkeTestSupport
import Testing

@Suite(.requiresLocalMachine)
struct DesktopTests {
    @MainActor
    @Test
    func `empty session`() {
        checkSession(Desktop())
    }
}
