# Automated tests

The JSON model tests are a standalone Delphi console program. They use the
same model and save routines as the VCL application and require no test
framework or GUI.

From a RAD Studio command prompt, run these commands from the project folder:

```powershell
New-Item -ItemType Directory -Force tests\bin | Out-Null
msbuild.exe tests\JsonEditorModelTests.dproj /t:Build /p:Config=Release /p:Platform=Win32
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
tests\bin\JsonEditorModelTests.exe
```

The runner exits with a non-zero status if any test fails. The test cases cover
round-trip JSON serialization, editing strings/numbers/booleans, inserting each
JSON value type into arrays, deleting array items, rejecting invalid edits, and
saving and reparsing the resulting file while checking its indentation and
CRLF line endings.
