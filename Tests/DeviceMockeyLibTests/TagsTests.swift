import DeviceMockeyLib
import Testing

struct TagsTests {
    @Test func tagsAreNormalized() {
        let tags = Tags(["Regression  smoke", "REGRESSION"])

        #expect(tags.words == ["regression", "smoke"])
    }

    @Test func aTextIsSplitOnEveryKindOfWhitespace() {
        let tags = Tags(["smoke\tcrm\ndemo  alpha"])

        #expect(tags.words == ["alpha", "crm", "demo", "smoke"])
    }

    @Test func tagsAreEqualWhateverTheOrderAndTheLetterCaseOfTheTexts() {
        #expect(Tags(["Smoke", "crm"]) == Tags(["CRM smoke"]))
    }

    @Test(arguments: [[String](), [""], ["  ", "\n"]])
    func textsWithoutAWordGiveNoTags(texts: [String]) {
        let tags = Tags(texts)

        #expect(tags.isEmpty)
        #expect(tags == Tags.empty)
    }
}
