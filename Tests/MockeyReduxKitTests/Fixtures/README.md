# Fixture documents

The definitions documents in this directory are copied from the tests of Mockey Redux (`mockey-kt`, <https://github.com/dnedrow/MockeyRedux>) at commit `dd3fabc233a1d267101c78d54176bdbef6642cfb`. They are the contract between the two repositories: this package has to read them as Mockey Redux means them.

| File | Origin in `mockey-core/src/test/kotlin/io/github/dnedrow/mockey/core` |
|---|---|
| `full.json` | The document of `definitionsAreWrittenInThisForm` in `model/ModelSerializationTest.kt`, with `"formatVersion": 1` added in front and an indent of two spaces. It holds every kind of definition and every setting. |
| `small.json` | `smallDocument` in `engine/EngineImportExportTest.kt`, byte for byte. That test compares it with what an engine exports. |
| `empty.json` | The text that `anEngineWithoutDefinitionsExportsADocumentWithTheFormatVersion` in `engine/EngineImportExportTest.kt` expects of an engine without definitions, byte for byte. |

## Cases of other tests

The tests of routing, scenario responses, and rule sets hold no document: each test builds its definitions in code. They take over cases of the tests of Mockey Redux at the same commit, from these test classes in `mockey-core/src/test/kotlin/io/github/dnedrow/mockey/core`:

| Tests of this package | Test classes of Mockey Redux |
|---|---|
| `TargetTests` | `routing/TargetTest.kt` |
| `PercentDecodingTests` | `routing/TargetTest.kt` and `request/MockRequestTest.kt` |
| `URLPatternTests` | `routing/UrlPatternTest.kt` |
| `TwistingTests` | `routing/TwistingTest.kt` |
| `RoutingTableTests` | `routing/RoutingTableTest.kt` |
| `RuleSetReadingTests` | `inspection/RuleSetTest.kt` |
| `RuleEvaluationTests` and `RuleTypeTests` | `inspection/RuleEvaluationTest.kt` |
| `DesignationTests` | `definitions/DesignationsTest.kt` |
| `ScenarioMatchingTests` and `EvaluationTextTests` | `response/ScenarioMatchingTest.kt` |
| `ScenarioResponseTests` | `response/ScenarioResponseTest.kt` |
| `ScenarioAnswerTests` | `response/StaticModeTest.kt`, `response/DynamicModeTest.kt`, and `response/ResponseDelayTest.kt` |
| `ResponseDelayTests` | `response/ResponseDelayTest.kt` |
| `HandledRequestTests` and `UnansweredRequestTests` | `engine/RequestHandlingTest.kt` |

`RuleSetsTests` holds the rule set and the regular expressions of `docs/rules.md`.

A case is taken over where it holds for this package. The cases of what the package does not do are left out: targets that are relative to a mock endpoint, forwarding to a real service, the history, inspection, and the tag filter.

To take over a newer state of Mockey Redux, copy the documents again, compare these test classes with the tests here, and name the new commit here.
