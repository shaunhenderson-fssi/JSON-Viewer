program JsonEditorModelTests;

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, System.JSON,
  JsonEditorModel in '..\JsonEditorModel.pas';

type
  TTestProc = procedure;

const
  FixtureJson =
    '{"text":"original","count":10,"enabled":true,"nothing":null,' +
    '"items":["first",2,false,{"ok":true},[3]],' +
    '"nested":{"items":[1]}}';

var
  PassedTests: Integer;
  FailedTests: Integer;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

function ParseJson(const AText: string): TJSONValue;
begin
  Result := TJSONObject.ParseJSONValue(AText);
  if Result = nil then
    raise Exception.Create('Test JSON is invalid.');
end;

procedure CheckJsonEquals(const AActual: TJSONValue;
  const AExpected: string);
var
  Expected: TJSONValue;
begin
  Expected := ParseJson(AExpected);
  try
    Check(AActual.ToJSON = Expected.ToJSON,
      'Expected ' + Expected.ToJSON + ', got ' + AActual.ToJSON);
  finally
    Expected.Free;
  end;
end;

procedure RunTest(const AName: string; ATest: TTestProc);
begin
  try
    ATest;
    Inc(PassedTests);
    Writeln('PASS ', AName);
  except
    on E: Exception do
    begin
      Inc(FailedTests);
      Writeln('FAIL ', AName, ': ', E.Message);
    end;
  end;
end;

procedure TestBuildPreservesJsonTypes;
var
  Source: TJSONValue;
  Built: TJSONValue;
  Root: TJsonEditorNode;
  ObjectValue: TJSONObject;
  Items: TJSONArray;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Built := nil;
  try
    Built := BuildJson(Root);
    CheckJsonEquals(Built, FixtureJson);
    ObjectValue := TJSONObject(Built);
    Check(ObjectValue.GetValue('text') is TJSONString,
      'String value changed type.');
    Check(ObjectValue.GetValue('count') is TJSONNumber,
      'Number value changed type.');
    Check(ObjectValue.GetValue('enabled') is TJSONBool,
      'Boolean value changed type.');
    Check(ObjectValue.GetValue('nothing') is TJSONNull,
      'Null value changed type.');
    Items := TJSONArray(ObjectValue.GetValue('items'));
    Check(Items.Count = 5, 'Array items changed count.');
    Check(Items[0] is TJSONString, 'Array string changed type.');
    Check(Items[1] is TJSONNumber, 'Array number changed type.');
    Check(Items[2] is TJSONBool, 'Array boolean changed type.');
    Check(Items[3] is TJSONObject, 'Array object changed type.');
    Check(Items[4] is TJSONArray, 'Array array changed type.');
  finally
    Built.Free;
    Root.Free;
    Source.Free;
  end;
end;

procedure TestEditingScalarValues;
var
  Source: TJSONValue;
  Edited: TJSONValue;
  Root: TJsonEditorNode;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Edited := nil;
  try
    Edited := BuildJsonWithValue(Root, Root.Children[0], '"changed\ntext"');
    Check(TJSONObject(Edited).GetValue('text') is TJSONString,
      'Edited string changed type.');
    Check(TJSONString(TJSONObject(Edited).GetValue('text')).Value =
      'changed' + #10 + 'text', 'Edited string was not unescaped correctly.');
    Edited.Free;
    Edited := BuildJsonWithValue(Root, Root.Children[1], '-2.75e2');
    Check(TJSONObject(Edited).GetValue('count') is TJSONNumber,
      'Edited number changed type.');
    Check(TJSONNumber(TJSONObject(Edited).GetValue('count')).AsDouble = -275,
      'Edited number has the wrong value.');
    Edited.Free;
    Edited := BuildJsonWithValue(Root, Root.Children[2], 'false');
    Check(TJSONObject(Edited).GetValue('enabled') is TJSONBool,
      'Edited boolean changed type.');
    Check(not TJSONBool(TJSONObject(Edited).GetValue('enabled')).AsBoolean,
      'Edited boolean has the wrong value.');
    Check(Root.Children[0].ValueText = '"original"',
      'Editing changed the original editor tree.');
  finally
    Edited.Free;
    Root.Free;
    Source.Free;
  end;
end;

procedure TestRejectsInvalidEdits;
var
  Source: TJSONValue;
  Edited: TJSONValue;
  Root: TJsonEditorNode;
  Raised: Boolean;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Edited := nil;
  try
    Raised := False;
    try
      Edited := BuildJsonWithValue(Root, Root.Children[1], '"not a number"');
    except
      on E: Exception do
        Raised := True;
    end;
    Check(Raised, 'Editing a number with a string should fail.');
    Check(Root.Children[1].ValueText = '10',
      'A rejected edit changed the original value.');
  finally
    Edited.Free;
    Root.Free;
    Source.Free;
  end;
end;

procedure TestArrayInsertions;
const
  Values: array[0..5] of string =
    ('"added"', '42', 'true', 'null', '[]', '{"new":false}');
var
  Source: TJSONValue;
  Updated: TJSONValue;
  Root: TJsonEditorNode;
  ArrayNode: TJsonEditorNode;
  Items: TJSONArray;
  Added: TJSONValue;
  ExpectedItem: TJSONValue;
  I: Integer;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Updated := nil;
  try
    ArrayNode := Root.Children[4];
    for I := Low(Values) to High(Values) do
    begin
      Updated := BuildJsonWithArrayItem(Root, ArrayNode, Values[I]);
      Items := TJSONArray(TJSONObject(Updated).GetValue('items'));
      Check(Items.Count = 6, 'Inserted array item has the wrong position/count.');
      Added := Items[5];
      case I of
        0: Check(Added is TJSONString, 'Inserted string has the wrong type.');
        1: Check(Added is TJSONNumber, 'Inserted number has the wrong type.');
        2: Check(Added is TJSONBool, 'Inserted boolean has the wrong type.');
        3: Check(Added is TJSONNull, 'Inserted null has the wrong type.');
        4: Check(Added is TJSONArray, 'Inserted array has the wrong type.');
        5: Check(Added is TJSONObject, 'Inserted object has the wrong type.');
      end;
      ExpectedItem := ParseJson(Values[I]);
      try
        Check(Added.ToJSON = ExpectedItem.ToJSON,
          'Inserted array item has the wrong value.');
      finally
        ExpectedItem.Free;
      end;
      Updated.Free;
      Updated := nil;
    end;
    Updated := BuildJsonWithArrayItem(Root, Root.Children[5].Children[0], '2');
    CheckJsonEquals(Updated,
      '{"text":"original","count":10,"enabled":true,"nothing":null,' +
      '"items":["first",2,false,{"ok":true},[3]],' +
      '"nested":{"items":[1,2]}}');
  finally
    Updated.Free;
    Root.Free;
    Source.Free;
  end;
end;

procedure TestArrayDeletion;
var
  Source: TJSONValue;
  Updated: TJSONValue;
  Root: TJsonEditorNode;
  ArrayNode: TJsonEditorNode;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Updated := nil;
  try
    ArrayNode := Root.Children[4];
    Updated := BuildJsonWithoutArrayItem(Root, ArrayNode, 1);
    CheckJsonEquals(Updated,
      '{"text":"original","count":10,"enabled":true,"nothing":null,' +
      '"items":["first",false,{"ok":true},[3]],"nested":{"items":[1]}}');
  finally
    Updated.Free;
    Root.Free;
    Source.Free;
  end;
end;

procedure TestSaveAfterEditing;
var
  Source: TJSONValue;
  Edited: TJSONValue;
  Saved: TJSONValue;
  Root: TJsonEditorNode;
  EditedRoot: TJsonEditorNode;
  FileName: string;
  SavedText: string;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Edited := nil;
  EditedRoot := nil;
  Saved := nil;
  FileName := TPath.GetTempFileName;
  try
    Edited := BuildJsonWithArrayItem(Root, Root.Children[4], 'false');
    EditedRoot := CreateEditorNode(Edited, '');
    SaveJsonFile(EditedRoot, FileName);
    SavedText := TFile.ReadAllText(FileName, TEncoding.UTF8);
    Check(Pos(#13#10, SavedText) > 0,
      'Saved JSON should use CRLF line endings.');
    Check(Pos(#10, StringReplace(SavedText, #13#10, '', [rfReplaceAll])) = 0,
      'Saved JSON should not contain bare LF characters.');
    Check(Pos(#13#10 + '  "text": "original",', SavedText) > 0,
      'Saved JSON should indent object properties with two spaces.');
    Check(Pos(#13#10 + '      "ok": true', SavedText) > 0,
      'Saved nested JSON should use an additional two-space indent.');
    Saved := ParseJson(SavedText);
    CheckJsonEquals(Saved,
      '{"text":"original","count":10,"enabled":true,"nothing":null,' +
      '"items":["first",2,false,{"ok":true},[3],false],' +
      '"nested":{"items":[1]}}');
  finally
    Saved.Free;
    EditedRoot.Free;
    Edited.Free;
    Root.Free;
    Source.Free;
    TFile.Delete(FileName);
  end;
end;

procedure TestRejectsInvalidArrayItem;
var
  Source: TJSONValue;
  Updated: TJSONValue;
  Root: TJsonEditorNode;
  Raised: Boolean;
begin
  Source := ParseJson(FixtureJson);
  Root := CreateEditorNode(Source, '');
  Updated := nil;
  try
    Raised := False;
    try
      Updated := BuildJsonWithArrayItem(Root, Root.Children[4], '{invalid}');
    except
      on E: Exception do
        Raised := True;
    end;
    Check(Raised, 'Invalid JSON array item should fail.');
  finally
    Updated.Free;
    Root.Free;
    Source.Free;
  end;
end;

begin
  RunTest('Build preserves JSON types', TestBuildPreservesJsonTypes);
  RunTest('Edit string, number, and boolean', TestEditingScalarValues);
  RunTest('Reject invalid scalar edits', TestRejectsInvalidEdits);
  RunTest('Insert every JSON value type in arrays', TestArrayInsertions);
  RunTest('Delete array item and preserve order', TestArrayDeletion);
  RunTest('Save updated JSON and parse it again', TestSaveAfterEditing);
  RunTest('Reject invalid array item', TestRejectsInvalidArrayItem);
  Writeln(Format('%d passed, %d failed.', [PassedTests, FailedTests]));
  if FailedTests > 0 then
    Halt(1);
end.
