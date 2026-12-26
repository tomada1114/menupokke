import Foundation
@testable import MenuPokkeCore
import MenuPokkeTestSupport
import Testing

struct PocketTests {
    @Test
    func `restored layout`() throws {
        var plan = Layout()
        plan.add("Tools")
        plan.move("one", to: 1, before: nil)
        plan.move("two", to: 1, before: "one")
        plan.move("two", to: 1, before: "two")
        let saved = try JSONEncoder().encode(plan)
        let copy = try JSONDecoder().decode(Layout.self, from: saved)
        #expect(copy.groups[1].items == ["two", "one"])
        #expect(copy.hidden(running: ["one", "new"]) == ["one"])
        #expect(copy.hidden(running: []).isEmpty)
        #expect(copy.hidden(running: ["two"]) == ["two"])
        plan.move("one", to: 0, before: nil)
        plan.move("two", to: nil, before: nil)
        plan.remove(1)
        #expect(plan.groups.count == 1)
        #expect(plan.groups[0].items == ["one"])
    }
}

@MainActor
@Test
func lifecycle() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let fake = FakeSession()
    checkSession(fake)
    let model = Pocket(session: fake, defaults: defaults)
    model.update(trusted: true, running: ["app", "new"], found: ["app", "new"])
    model.add("Dev")
    model.hover = true
    model.move("app", to: 1, before: nil)
    #expect(fake.current == ["app"])
    #expect(model.visible == ["new"])
    model.pause(true)
    #expect(fake.current.isEmpty)
    let next = Pocket(session: fake, defaults: defaults)
    #expect(next.hover)
    #expect(next.title(1) == "Dev")
    #expect(next.sections.count == 2)
    #expect(next.items(1) == ["app"])
    next.update(trusted: true, running: ["app"], found: [])
    #expect(fake.current == ["app"])
    next.update(trusted: false, running: ["app"], found: [])
    #expect(fake.current.isEmpty)
    fake.succeeds = false
    next.update(trusted: true, running: ["app"], found: [])
    #expect(next.failed && next.paused)
    #expect(fake.current.isEmpty)
    next.remove(1)
    #expect(next.items(0) == ["app"])
    defaults.set(Data(), forKey: "pokke.layout.v1")
    #expect(Pocket(session: fake, defaults: defaults).invalid)
}
