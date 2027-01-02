package issues.testcases;

/**
 * callbacks with values that only compile if their expected type is known, even though a part of it is not
 */
class ExpectedReturnTypes
{
  static function main()
  {
    trace(getLabel(() -> {label: calculate(), value: calculate()}));
    trace(getLabel(() ->
    {
      var value:Int = calculate();
      if (value > 5) return {label: 9, value: value};
      return {label: value, value: value};
    }));
    trace(getLabels(() -> [for (index in 0...2) {label: index, value: "text"}]));
    trace(isRed(() -> {color: RED, value: calculate()}));
    trace(callTwice(() -> []), callTwice(() -> calculate() > 5 ? null : [calculate()]));
    trace(apply(() -> value -> value + calculate()));
  }

  static function calculate():Int
  {
    return 1;
  }

  static function getLabel<T>(callback:() -> {label:ExpectedReturnTypesLabel, value:T}):String
  {
    return callback().label.toText();
  }

  static function getLabels<T>(callback:() -> Array<{label:ExpectedReturnTypesLabel, value:T}>):Array<String>
  {
    return [for (item in callback()) item.label.toText()];
  }

  static function isRed<T>(callback:() -> {color:ExpectedReturnTypesColor, value:T}):Bool
  {
    return callback().color == RED;
  }

  static function callTwice<T>(callback:() -> Array<T>):Array<T>
  {
    callback();
    return callback();
  }

  static function apply<T>(callback:() -> (T -> T)):Bool
  {
    return callback() != null;
  }
}

abstract ExpectedReturnTypesLabel(String)
{
  inline function new(text:String)
  {
    this = text;
  }

  @:from static function fromInt(value:Int):ExpectedReturnTypesLabel
  {
    return new ExpectedReturnTypesLabel("label " + value);
  }

  public function toText():String
  {
    return this;
  }
}

enum abstract ExpectedReturnTypesColor(Int)
{
  var RED = 1;
  var BLUE = 2;
}
