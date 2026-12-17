# JSON Viewer

JSON Viewer is a desktop application for opening, inspecting, editing, and
saving JSON files on Windows. It is built with Delphi and the VCL, and presents
JSON as an expandable tree instead of a long text document.

The application is intended for configuration files and other human-readable
JSON data. A file such as [example.json](example.json) can be used to explore
the interface.

## Features

- Open a `.json` file, or another file, through **File > Open**.
- Show a wait message and busy cursor while preparing a file, with progress
  while building its tree.
- Browse objects and nested arrays in a tree view.
- Search keys or values with **Edit > Find** or **Ctrl+F**.
- Expand and collapse objects and arrays.
- Edit string, number, and boolean values.
- Add string, number, boolean, null, array, or object values to an array.
- Delete an item selected inside an array.
- Save changes back to the original file, or choose a file name for the first
  save.
- Preserve JSON value types and nested structure.
- Display an error instead of applying an invalid edit.

## Using the application

1. Start `JSON Viewer.exe`.
2. Choose **File > Open** and select a JSON file.
3. Browse the tree:
   - `{}:` identifies an object.
   - `[]:` identifies an array.
   - Array items are shown with indexes such as `[0]`, `[1]`, and `[2]`.
   - Scalar values are shown as `key: value`.
   - Roots with more than 500 immediate items start collapsed; expand them as
     needed.
4. Press **Ctrl+F** (or choose **Edit > Find**) to search for text in keys or
   values. Search is case-insensitive and matches partial text. A match is
   selected in the tree, with its containing objects and arrays expanded. If
   there is no match, the application displays a message.
5. Use one of these methods to edit a string, number, or boolean:
   - Double-click the value.
   - Right-click the value and choose **Edit value...**.
6. Enter the replacement using JSON syntax. For example:
   - String: `"new text"`
   - Number: `42` or `-2.75e2`
   - Boolean: `true` or `false`
7. To add an array item, right-click the array node and choose
   **Add array item...**, then enter any valid JSON value.
8. To delete an array item, right-click the item and choose
   **Delete array item**.
9. Choose **File > Save** to save the document.

Opening an invalid JSON file or entering an invalid replacement is rejected
with an error message. The existing editor document is not changed by a rejected
edit.

### Current editing scope

The tree view is an editor for values and array items, rather than a general
JSON text editor. It can edit existing string, number, and boolean values and
modify array contents. Null values are displayed but cannot be edited. Object
keys and the structure of objects cannot currently be renamed or rearranged
from the interface.

## Running a build

### Prerequisites

- Windows
- Embarcadero RAD Studio or a Delphi installation that provides `msbuild.exe`
  and the Delphi VCL

Open a RAD Studio command prompt in the project directory, then run:

```powershell
msbuild.exe JSON_Viewer.dproj /t:Build /p:Config=Release /p:Platform=Win32
```

The Win32 executable is written to:

```text
Win32\Release\JSON Viewer.exe
```

For a Debug build, replace `Release` with `Debug`.

To build a 64-bit target, use `Platform=Win64` if that configuration is
available in your RAD Studio installation. The output is then placed under
`Win64\Release` or `Win64\Debug`.

## Automated tests

The model and save behavior are covered by a standalone console test program,
with no GUI or third-party test framework required.

See [TESTING.md](TESTING.md) for the commands and test coverage.

## Developer overview

The project is organized around a small JSON editor model and a VCL form:

- [JSON_Viewer.dpr](JSON_Viewer.dpr) - application entry point.
- [Unit1.pas](Unit1.pas) - VCL form, menu actions, tree view, dialogs, and file
  open/save handling.
- [Unit1.dfm](Unit1.dfm) - form and menu layout.
- [JsonEditorModel.pas](JsonEditorModel.pas) - JSON tree model and pure model
  operations used to edit, add, delete, rebuild, and save JSON.
- [tests/JsonEditorModelTests.dpr](tests/JsonEditorModelTests.dpr) -
  standalone model and round-trip test runner.
- [example.json](example.json) - example data that can be opened in the app.

`JsonEditorModel.pas` converts the Delphi `TJSONValue` document into
`TJsonEditorNode` objects. Each node points to the source value and, for
objects and arrays, owns child editor nodes. When the application makes a
change, it validates the replacement, rebuilds a new `TJSONValue` document, and
refreshes the tree.

The save operation rebuilds the complete JSON document and writes UTF-8 text
with two-space indentation and CRLF line endings.