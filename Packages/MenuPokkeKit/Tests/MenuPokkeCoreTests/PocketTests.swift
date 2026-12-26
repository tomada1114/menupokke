import Foundation
@testable import MenuPokkeCore
import MenuPokkeTestSupport
import Testing

struct PocketTests {
    @Test
    func `restored layout`() throws {
        var plan = Layout()

        plan.move("one", stored: true, before: nil)
        plan.move("two", stored: true, before: "one")
        plan.move("two", stored: true, before: "two")
        let saved = try JSONEncoder().encode(plan)
        let copy = try JSONDecoder().decode(Layout.self, from: saved)
        #expect(copy.items == ["two", "one"])
        #expect(copy.hidden(running: ["one", "new"]) == ["one"])
        #expect(copy.hidden(running: []).isEmpty)
        #expect(copy.hidden(running: ["two"]) == ["two"])
        plan.move("one", stored: true, before: nil)
        plan.move("two", stored: false, before: nil)
        #expect(plan.outside == ["two"])
        #expect(plan.items == ["one"])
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

    model.hover = true
    model.move("app", stored: true, before: nil)
    #expect(fake.current == ["app"])
    #expect(model.visible == ["new"])
    model.pause(true)
    #expect(fake.current.isEmpty)
    let next = Pocket(session: fake, defaults: defaults)
    #expect(next.hover)
    #expect(next.visible.isEmpty)
    #expect(next.items == ["app"])
    next.update(trusted: true, running: ["app"], found: [])
    #expect(fake.current == ["app"])
    next.update(trusted: false, running: ["app"], found: [])
    #expect(fake.current.isEmpty)
    fake.succeeds = false
    next.update(trusted: true, running: ["app"], found: [])
    #expect(next.failed && next.paused)
    #expect(fake.current.isEmpty)
    #expect(next.items == ["app"])
    defaults.set(Data(), forKey: "pokke.layout.v1")
    #expect(Pocket(session: fake, defaults: defaults).invalid)
}

@MainActor
@Test
func `ungroup only selected owner`() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let fake = FakeSession()
    let model = Pocket(session: fake, defaults: defaults)
    let apps: Set = ["badge", "other"]
    model.update(trusted: true, running: apps, found: apps)

    for key in apps.sorted() { model.move(key, stored: true, before: nil) }
    model.move("badge", stored: false, before: nil)
    #expect(fake.current == ["other"])
    #expect(model.items == ["other"])
    let next = Pocket(session: fake, defaults: defaults)
    next.update(trusted: true, running: ["other"], found: [])
    next.update(trusted: true, running: apps, found: [])
    #expect(next.visible == ["badge"])
    #expect(next.replacements(displayed: []) == ["badge"])
    #expect(next.replacements(displayed: ["badge"]).isEmpty)
    #expect(next.tucked == ["other"])
    #expect(next.items == ["other"])
    next.move("badge", stored: true, before: nil)
    #expect(next.visible.isEmpty)
    #expect(next.tucked == apps)
    #expect(next.replacements(displayed: []).isEmpty)
}

@MainActor
@Test
func `migrate old groups`() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let legacy = """
    {"version":1,"hover":true,"groups":[{"title":"","items":["b","a"]},{"title":"Work","items":["c","b"]}]}
    """
    defaults.set(Data(legacy.utf8), forKey: "pokke.layout.v1")
    let model = Pocket(session: FakeSession(), defaults: defaults)
    #expect(model.items == ["b", "a", "c"])
    #expect(model.hover)
    #expect(!model.invalid)
    #expect(Pocket(session: FakeSession(), defaults: defaults).items == model.items)
}

@MainActor
@Test
func `temporary selection keeps other owners hidden`() throws {
    let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
    let fake = FakeSession()
    let model = Pocket(session: fake, defaults: defaults)
    let apps: Set = ["one", "two", "outside"]
    model.update(trusted: true, running: apps, found: apps)
    model.move("one", stored: true, before: nil)
    model.move("two", stored: true, before: nil)
    model.select("outside")
    #expect(fake.current == ["one", "two"])
    model.select("one")
    #expect(fake.current == ["two"])
    model.select("two")
    #expect(fake.current == ["one"])
    model.select(nil)
    #expect(fake.current == ["one", "two"])
    #expect(model.items == ["one", "two"])
    fake.restore()
    model.reconcile(displayed: apps)
    #expect(fake.current == ["one", "two"])
}
