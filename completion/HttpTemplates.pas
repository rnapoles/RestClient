(* HttpTemplates - the built in code templates, in the DCI format of
   TSynEditAutoComplete. "|" is where the caret ends up; "$Param(text)" is a
   field that Tab walks through (needs EnableMakros=true). *)
unit HttpTemplates;

{$mode objfpc}{$H+}

interface

uses
  Classes;

procedure GetHttpTemplates(AList: TStrings);

implementation

const
  Macros = '$(AttributesStart)' + LineEnding + 'EnableMakros=true' + LineEnding +
    '$(AttributesEnd)' + LineEnding;
  NL = LineEnding;
  Url = '$Param(https://api.example.com)';
  JsonBody = 'Content-Type: application/json' + NL + NL +
    '{' + NL + '  "$Param(field)": "$Param(value)"|' + NL + '}';

procedure GetHttpTemplates(AList: TStrings);
begin
  AList.Text :=
    '[get | GET request]' + NL + Macros +
      'GET ' + Url + NL + 'Accept: $Param(application/json)|' + NL +
    '[post | POST with a JSON body]' + NL + Macros +
      'POST ' + Url + NL + JsonBody + NL +
    '[put | PUT with a JSON body]' + NL + Macros +
      'PUT ' + Url + NL + JsonBody + NL +
    '[patch | PATCH with a JSON body]' + NL + Macros +
      'PATCH ' + Url + NL + JsonBody + NL +
    '[delete | DELETE request]' + NL + Macros +
      'DELETE ' + Url + '|' + NL +
    '[req | new request block]' + NL + Macros +
      '### $Param(title)' + NL + 'GET ' + Url + '|' + NL +
    '[json | JSON content type]' + NL + Macros +
      'Content-Type: application/json|' + NL +
    '[form | form encoded body]' + NL + Macros +
      'Content-Type: application/x-www-form-urlencoded' + NL + NL +
      '$Param(key)=$Param(value)|' + NL +
    '[bearer | Bearer authorization]' + NL + Macros +
      'Authorization: Bearer {{$Param(token)}}|' + NL +
    '[basic | Basic authorization]' + NL + Macros +
      'Authorization: Basic $Param(credentials)|' + NL +
    '[var | variable declaration]' + NL + Macros +
      '@$Param(name) = $Param(value)|' + NL +
    '[name | request name]' + NL + Macros +
      '# @name $Param(name)|' + NL +
    '[prompt | ask for a value]' + NL + Macros +
      '# @prompt $Param(name) $Param(description)|' + NL +
    '[assert | response assertion]' + NL + Macros +
      '# @assert status == $Param(200)|' + NL +
    '[ref | value of another response]' + NL + Macros +
      '{{$Param(request).response.body.$.$Param(field)}}|' + NL +
    '[date | today]' + NL + Macros +
      '$Date(yyyy-mm-dd)|';
end;

end.
