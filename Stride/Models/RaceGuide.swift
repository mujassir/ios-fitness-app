import Foundation

/// The preparation guide on the race screen: short, general tips to tick off.
/// Written for RunCheck; organisers' own guides are linked, not copied.
enum RaceGuide {
    struct Item: Identifiable, Sendable {
        /// Saved when ticked, so never change one that has shipped.
        let id: String
        let text: LocalizedStringResource
    }

    struct Section: Identifiable, Sendable {
        let id: String
        let title: LocalizedStringResource
        let symbol: String
        let items: [Item]
    }

    static let sections: [Section] = [
        Section(id: "long", title: "Long runs", symbol: "figure.run", items: [
            Item(id: "long.easy", text: "Run them slowly enough to talk."),
            Item(id: "long.practice", text: "Practise what you'll eat, drink and wear in the race."),
            Item(id: "long.rest", text: "Rest or go easy the day after."),
        ]),
        Section(id: "kit", title: "Shoes and kit", symbol: "shoe.fill", items: [
            Item(id: "kit.shoes", text: "Race in shoes you've already run in, not new ones."),
            Item(id: "kit.clothes", text: "Pick clothes that don't rub on a long run."),
            Item(id: "kit.bib", text: "Find out when and where to collect your race number."),
        ]),
        Section(id: "food", title: "Food, water and sleep", symbol: "fork.knife", items: [
            Item(id: "food.water", text: "Drink regularly on hot days and long runs."),
            Item(id: "food.familiar", text: "Eat familiar food the day before."),
            Item(id: "food.sleep", text: "Get good sleep all week, not only the last night."),
        ]),
        Section(id: "morning", title: "Race morning", symbol: "sunrise.fill", items: [
            Item(id: "morning.start", text: "Check your start time and how you'll get there."),
            Item(id: "morning.early", text: "Arrive early enough to warm up and queue."),
            Item(id: "morning.pace", text: "Start slower than you feel like."),
        ]),
    ]
}
