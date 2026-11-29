# Fixture documents

The definitions documents in this directory are copied from the tests of Mockey Redux (`mockey-kt`, <https://github.com/dnedrow/MockeyRedux>) at commit `dd3fabc233a1d267101c78d54176bdbef6642cfb`. They are the contract between the two repositories: this package has to read them as Mockey Redux means them.

| File | Origin in `mockey-core/src/test/kotlin/io/github/dnedrow/mockey/core` |
|---|---|
| `full.json` | The document of `definitionsAreWrittenInThisForm` in `model/ModelSerializationTest.kt`, with `"formatVersion": 1` added in front and an indent of two spaces. It holds every kind of definition and every setting. |
| `small.json` | `smallDocument` in `engine/EngineImportExportTest.kt`, byte for byte. That test compares it with what an engine exports. |
| `empty.json` | The text that `anEngineWithoutDefinitionsExportsADocumentWithTheFormatVersion` in `engine/EngineImportExportTest.kt` expects of an engine without definitions, byte for byte. |

To take over a newer state of Mockey Redux, copy the documents again, and name the new commit here.
