// ******************************************************************************
// System : JSON Viewer
// Module : Base unit
// Purpose: Handle JSON document editing and display
// Author : Shaun (Bill) Henderson, 2026
// ******************************************************************************
unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes,
  System.Generics.Collections, System.JSON, System.IOUtils, System.UITypes,
  JsonEditorModel,
  Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.Dialogs, Vcl.Menus, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.ComCtrls;

type
  TForm1 = class(TForm)
    MainMenu1: TMainMenu;
    mnuFile: TMenuItem;
    mnuOpen: TMenuItem;
    mnuSave: TMenuItem;
    Label1: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure mnuOpenClick(Sender: TObject);
    procedure mnuSaveClick(Sender: TObject);
    procedure EditValueClick(Sender: TObject);
    procedure AddArrayItemClick(Sender: TObject);
    procedure DeleteArrayItemClick(Sender: TObject);
    procedure TreeViewMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure PopupMenuPopup(Sender: TObject);
  private
    FTreeView: TTreeView;
    FPopupMenu: TPopupMenu;
    FEditValueMenuItem: TMenuItem;
    FAddArrayItemMenuItem: TMenuItem;
    FDeleteArrayItemMenuItem: TMenuItem;
    FEditorRoot: TJsonEditorNode;
    FJsonDocument: TJSONValue;
    FCurrentFile: string;
    procedure ClearEditor;
    procedure BuildTreeNode(ANode: TJsonEditorNode; AParent: TTreeNode);
    function SelectedNode: TJsonEditorNode;
    procedure LoadJson(const AFileName: string);
    procedure RefreshEditor(var ADocument: TJSONValue);
  end;

var
  Form1: TForm1;

const
  CURLY_BRACE = '{}';
  SQUARE_BRACKET = '[]';
  STRING_TEXT = '""';

implementation

{$R *.dfm}

procedure TForm1.FormCreate(Sender: TObject);
var
  MenuItem: TMenuItem;
begin
  Caption := 'JSON Viewer';
  Position := poScreenCenter;
  ClientWidth := 960;
  ClientHeight := 680;

  FTreeView := TTreeView.Create(Self);
  FTreeView.Parent := Self;
  FTreeView.Align := alClient;
  FTreeView.ReadOnly := True;
  FTreeView.HideSelection := False;
  FTreeView.Indent := 20;
  FTreeView.ShowButtons := True;
  FTreeView.ShowLines := True;
  FTreeView.ShowRoot := True;
  FTreeView.OnMouseDown := TreeViewMouseDown;
  FTreeView.OnDblClick := EditValueClick;

  FPopupMenu := TPopupMenu.Create(Self);
  FPopupMenu.OnPopup := PopupMenuPopup;
  FTreeView.PopupMenu := FPopupMenu;

  FEditValueMenuItem := TMenuItem.Create(FPopupMenu);
  FEditValueMenuItem.Caption := 'Edit value...';
  FEditValueMenuItem.OnClick := EditValueClick;
  FPopupMenu.Items.Add(FEditValueMenuItem);

  MenuItem := TMenuItem.Create(FPopupMenu);
  MenuItem.Caption := '-';
  FPopupMenu.Items.Add(MenuItem);

  FAddArrayItemMenuItem := TMenuItem.Create(FPopupMenu);
  FAddArrayItemMenuItem.Caption := 'Add array item...';
  FAddArrayItemMenuItem.OnClick := AddArrayItemClick;
  FPopupMenu.Items.Add(FAddArrayItemMenuItem);

  FDeleteArrayItemMenuItem := TMenuItem.Create(FPopupMenu);
  FDeleteArrayItemMenuItem.Caption := 'Delete array item';
  FDeleteArrayItemMenuItem.OnClick := DeleteArrayItemClick;
  FPopupMenu.Items.Add(FDeleteArrayItemMenuItem);
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  ClearEditor;
end;

procedure TForm1.ClearEditor;
begin
  FTreeView.Items.Clear;
  FEditorRoot.Free;
  FEditorRoot := nil;
  FJsonDocument.Free;
  FJsonDocument := nil;
  FCurrentFile := '';
  Caption := 'JSON Viewer';
end;

procedure TForm1.BuildTreeNode(ANode: TJsonEditorNode; AParent: TTreeNode);
var
  TreeNode: TTreeNode;
  Child: TJsonEditorNode;
  DisplayName: string;
begin
  if AParent = nil then
    if ANode.Source is TJSONObject then
      DisplayName := CURLY_BRACE
    else if ANode.Source is TJSONArray then
      DisplayName := SQUARE_BRACKET
    else
      DisplayName := ANode.ValueText
  else if ANode.Source is TJSONObject then
    DisplayName := ANode.Key + ': ' + CURLY_BRACE
  else if ANode.Source is TJSONArray then
    DisplayName := ANode.Key + ': ' + SQUARE_BRACKET
  else
    DisplayName := ANode.Key + ': ' + ANode.ValueText;

  TreeNode := FTreeView.Items.AddChild(AParent, DisplayName);
  TreeNode.Data := ANode;

  for Child in ANode.Children do
    BuildTreeNode(Child, TreeNode);
end;

function TForm1.SelectedNode: TJsonEditorNode;
begin
  Result := nil;
  if (FTreeView.Selected <> nil) and (FTreeView.Selected.Data <> nil) then
    Result := TJsonEditorNode(FTreeView.Selected.Data);
end;

procedure TForm1.RefreshEditor(var ADocument: TJSONValue);
var
  NewRoot: TJsonEditorNode;
  CurrentFile: string;
  Installed: Boolean;
begin
  NewRoot := nil;
  Installed := False;
  CurrentFile := FCurrentFile;

  try
    NewRoot := JsonEditorModel.CreateEditorNode(ADocument, '');
    ClearEditor;
    FEditorRoot := NewRoot;
    NewRoot := nil;
    FJsonDocument := ADocument;
    ADocument := nil;
    Installed := True;
    FTreeView.Items.BeginUpdate;

    try
      BuildTreeNode(FEditorRoot, nil);
      FTreeView.Items[0].Expand(False);
    finally
      FTreeView.Items.EndUpdate;
    end;

    FCurrentFile := CurrentFile;
    if FCurrentFile <> '' then
      Caption := 'JSON Viewer - ' + ExtractFileName(FCurrentFile);
  except
    NewRoot.Free;

    if Installed then
      ClearEditor;

    raise;
  end;
end;

procedure TForm1.LoadJson(const AFileName: string);
var
  Parsed: TJSONValue;
  NewRoot: TJsonEditorNode;
  Installed: Boolean;
begin
  Parsed := TJSONObject.ParseJSONValue(TFile.ReadAllText(AFileName, TEncoding.UTF8));
  if Parsed = nil then
    raise Exception.Create('The file does not contain valid JSON.');

  NewRoot := nil;
  Installed := False;

  try
    NewRoot := JsonEditorModel.CreateEditorNode(Parsed, '');
    ClearEditor;
    FEditorRoot := NewRoot;
    NewRoot := nil;
    FJsonDocument := Parsed;
    Parsed := nil;
    Installed := True;
    FTreeView.Items.BeginUpdate;

    try
      BuildTreeNode(FEditorRoot, nil);
      FTreeView.Items[0].Expand(False);
    finally
      FTreeView.Items.EndUpdate;
    end;

    FCurrentFile := AFileName;
    Caption := 'JSON Viewer - ' + ExtractFileName(FCurrentFile);
  except
    NewRoot.Free;
    Parsed.Free;

    if Installed then
      ClearEditor;

    raise;
  end;
end;

procedure TForm1.TreeViewMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  TreeNode: TTreeNode;
begin
  if Button = mbRight then
  begin
    TreeNode := FTreeView.GetNodeAt(X, Y);

    if TreeNode <> nil then
      FTreeView.Selected := TreeNode;
  end;
end;

procedure TForm1.PopupMenuPopup(Sender: TObject);
var
  Node: TJsonEditorNode;
  TreeNode: TTreeNode;
begin
  Node := SelectedNode;
  FEditValueMenuItem.Enabled := (Node <> nil) and ((Node.Source is TJSONString) or (Node.Source is TJSONNumber) or (Node.Source is TJSONBool));
  FAddArrayItemMenuItem.Enabled := (Node <> nil) and (Node.Source is TJSONArray);

  TreeNode := FTreeView.Selected;
  FDeleteArrayItemMenuItem.Enabled := (TreeNode <> nil) and (TreeNode.Parent <> nil) and (TreeNode.Parent.Data <> nil) and (TJsonEditorNode(TreeNode.Parent.Data).Source is TJSONArray);
end;

procedure TForm1.EditValueClick(Sender: TObject);
var
  Node: TJsonEditorNode;
  JsonText: string;
  UpdatedDocument: TJSONValue;
begin
  Node := SelectedNode;

  if 
    (Node = nil) or 
    not (
      (Node.Source is TJSONString) or 
      (Node.Source is TJSONNumber) or 
      (Node.Source is TJSONBool)
    ) 
  then
    Exit;

  JsonText := Node.ValueText;

  if not InputQuery('Edit JSON value', 'Enter a JSON value of the same type:', JsonText) then
    Exit;

  UpdatedDocument := nil;
  try
    UpdatedDocument := BuildJsonWithValue(FEditorRoot, Node, JsonText);
    RefreshEditor(UpdatedDocument);
  except
    on E: Exception do
      MessageDlg('Could not edit the value:' + sLineBreak + E.Message, mtError, [mbOK], 0);
  end;

  UpdatedDocument.Free;
end;

procedure TForm1.AddArrayItemClick(Sender: TObject);
var
  ArrayNode: TJsonEditorNode;
  JsonText: string;
  UpdatedDocument: TJSONValue;
begin
  ArrayNode := SelectedNode;

  if (ArrayNode = nil) or not (ArrayNode.Source is TJSONArray) then
    Exit;

  JsonText := STRING_TEXT;

  if not InputQuery('Add array item', 'Enter a JSON value:', JsonText) then
    Exit;

  UpdatedDocument := nil;
  try
    UpdatedDocument := BuildJsonWithArrayItem(FEditorRoot, ArrayNode, JsonText);
    RefreshEditor(UpdatedDocument);
  except
    on E: Exception do
      MessageDlg('Could not add the array item:' + sLineBreak + E.Message, mtError, [mbOK], 0);
  end;
  UpdatedDocument.Free;
end;

procedure TForm1.DeleteArrayItemClick(Sender: TObject);
var
  TreeNode: TTreeNode;
  ArrayNode: TJsonEditorNode;
  ItemNode: TJsonEditorNode;
  I: Integer;
  ItemIndex: Integer;
  UpdatedDocument: TJSONValue;
begin
  TreeNode := FTreeView.Selected;

  if 
    (TreeNode = nil) or 
    (TreeNode.Parent = nil) or
    (TreeNode.Parent.Data = nil) 
  then
    Exit;

  ArrayNode := TJsonEditorNode(TreeNode.Parent.Data);
  ItemNode := SelectedNode;

  if not (ArrayNode.Source is TJSONArray) then
    Exit;

  UpdatedDocument := nil;
  try
    ItemIndex := -1;
    for I := 0 to ArrayNode.Children.Count - 1 do
      if ArrayNode.Children[I] = ItemNode then
      begin
        ItemIndex := I;
        Break;
      end;

    if ItemIndex < 0 then
      raise Exception.Create('Could not locate the selected array item.');

    UpdatedDocument := BuildJsonWithoutArrayItem(FEditorRoot, ArrayNode, ItemIndex);
    RefreshEditor(UpdatedDocument);
  except
    on E: Exception do
      MessageDlg('Could not delete the array item:' + sLineBreak + E.Message, mtError, [mbOK], 0);
  end;
  UpdatedDocument.Free;
end;

procedure TForm1.mnuOpenClick(Sender: TObject);
var
  Dialog: TOpenDialog;
begin
  Dialog := TOpenDialog.Create(Self);
  try
    Dialog.Filter := 'JSON files (*.json)|*.json|All files (*.*)|*.*';
    Dialog.DefaultExt := 'json';

    if Dialog.Execute then
      try
        LoadJson(Dialog.FileName);
        Label1.Visible := False;
      except
        on E: Exception do
          MessageDlg('Could not open the JSON file:' + sLineBreak + E.Message, mtError, [mbOK], 0);
      end;
  finally
    Dialog.Free;
  end;
end;

procedure TForm1.mnuSaveClick(Sender: TObject);
var
  Dialog: TSaveDialog;
  TargetFile: string;
begin
  if FEditorRoot = nil then
  begin
    MessageDlg('Open a JSON file before saving.', mtInformation, [mbOK], 0);
    Exit;
  end;

  TargetFile := FCurrentFile;
  if TargetFile = '' then
  begin
    Dialog := TSaveDialog.Create(Self);
    try
      Dialog.Filter := 'JSON files (*.json)|*.json|All files (*.*)|*.*';
      Dialog.DefaultExt := 'json';

      if not Dialog.Execute then
        Exit;

      TargetFile := Dialog.FileName;
    finally
      Dialog.Free;
    end;
  end;

  try
    SaveJsonFile(FEditorRoot, TargetFile);
    FCurrentFile := TargetFile;
    Caption := 'JSON Viewer - ' + ExtractFileName(FCurrentFile);
  except
    on E: Exception do
      MessageDlg('Could not save the JSON file:' + sLineBreak + E.Message, mtError, [mbOK], 0);
  end;
end;

end.
