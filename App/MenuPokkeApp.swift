import MenuPokkeCore
import MenuPokkePlatform
import MenuPokkeUI
import SwiftUI

@main
struct MenuPokkeApp: App {
    @NSApplicationDelegateAdaptor(Agent.self)
    private var agent
    var body: some Scene { Settings { EmptyView() } }
}
